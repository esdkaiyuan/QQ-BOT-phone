import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'ai_provider.dart';
import 'models/chat_message.dart';
import 'models/ai_config.dart';

/// Cloud AI Provider - calls OpenAI-compatible APIs
class CloudAIProvider implements AIProvider {
  final AIProviderConfig config;
  final Dio _dio;

  CloudAIProvider({required this.config})
      : _dio = Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 60),
        ));

  @override
  bool get isReady => config.isConfigured;

  @override
  Future<void> initialize() async {
    if (!config.isConfigured) {
      throw StateError('请填写 API URL、API Key 和模型名称');
    }
  }

  @override
  Future<void> dispose() async {
    _dio.close();
  }

  static Future<List<String>> fetchAvailableModels({
    required String apiUrl,
    required String apiKey,
  }) async {
    if (apiUrl.trim().isEmpty || apiKey.trim().isEmpty) {
      throw StateError('请先填写 API 地址和 API Key');
    }

    final dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 30),
    ));

    try {
      final response = await dio.get<dynamic>(
        _modelsUrl(apiUrl),
        options: Options(
          headers: {
            'Authorization': 'Bearer $apiKey',
            'Content-Type': 'application/json',
          },
        ),
      );
      return _parseModelIds(response.data);
    } finally {
      dio.close();
    }
  }

  @override
  Stream<String> generate(List<ChatMessage> messages) async* {
    final requestMessages = <Map<String, String>>[];

    // Add system prompt if configured
    if (config.systemPrompt.isNotEmpty) {
      requestMessages.add({'role': 'system', 'content': config.systemPrompt});
    }

    // Add conversation history
    for (final msg in messages) {
      requestMessages.add({
        'role': msg.role,
        'content': msg.content,
      });
    }

    try {
      final requestBody = <String, dynamic>{
        'model': config.modelName,
        'messages': requestMessages,
        'temperature': config.temperature,
        'stream': true,
      };
      if (config.apiUrl.contains('xiaomimimo.com')) {
        requestBody['max_completion_tokens'] = config.maxTokens;
      } else {
        requestBody['max_tokens'] = config.maxTokens;
      }

      final response = await _dio.post<ResponseBody>(
        _chatCompletionsUrl(config.apiUrl),
        data: requestBody,
        options: Options(
          headers: {
            'Authorization': 'Bearer ${config.apiKey}',
            'Content-Type': 'application/json',
          },
          responseType: ResponseType.stream,
        ),
      );

      final stream = response.data?.stream;
      if (stream == null) {
        yield '[错误: API 没有返回数据流]';
        return;
      }

      var buffer = '';
      await for (final chunk in stream) {
        buffer += utf8.decode(chunk, allowMalformed: true);
        final lines = buffer.split('\n');
        buffer = lines.removeLast();

        for (final line in lines) {
          final trimmed = line.trim();
          if (trimmed.startsWith('data:')) {
            final data = trimmed.substring(5).trim();
            if (data == '[DONE]') return;
            try {
              final parsed = jsonDecode(data);
              final content = parsed['choices']?[0]?['delta']?['content'];
              if (content != null && content.isNotEmpty) {
                yield content;
              }
            } catch (e) {
              // Skip malformed chunks
            }
          }
        }
      }

      if (buffer.trim().startsWith('data:')) {
        final data = buffer.trim().substring(5).trim();
        if (data != '[DONE]' && data.isNotEmpty) {
          try {
            final parsed = jsonDecode(data);
            final content = parsed['choices']?[0]?['delta']?['content'];
            if (content != null && content.isNotEmpty) yield content;
          } catch (_) {}
        }
      }
    } catch (e) {
      yield '[错误: $e]';
    }
  }

  static List<String> _parseModelIds(dynamic data) {
    final dynamic rawModels =
        data is Map ? (data['data'] ?? data['models'] ?? data['result']) : data;
    if (rawModels is! List) {
      throw StateError('模型列表返回格式不支持');
    }

    final ids = <String>{};
    for (final item in rawModels) {
      if (item is String && item.trim().isNotEmpty) {
        ids.add(item.trim());
      } else if (item is Map) {
        final id = item['id'] ?? item['model'] ?? item['name'];
        if (id != null && id.toString().trim().isNotEmpty) {
          ids.add(id.toString().trim());
        }
      }
    }

    final sorted = ids.toList()..sort();
    if (sorted.isEmpty) {
      throw StateError('未获取到可用模型');
    }
    return sorted;
  }

  static String _modelsUrl(String url) {
    final trimmed = url.trim();
    final withoutSlash = trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
    if (withoutSlash.endsWith('/models')) return withoutSlash;
    if (withoutSlash.endsWith('/chat/completions')) {
      return withoutSlash.substring(
            0,
            withoutSlash.length - '/chat/completions'.length,
          ) +
          '/models';
    }
    return '$withoutSlash/models';
  }

  static String _chatCompletionsUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.endsWith('/chat/completions')) return trimmed;
    final withoutSlash = trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
    return '$withoutSlash/chat/completions';
  }
}
