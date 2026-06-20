import 'package:flutter/services.dart';

import 'ai_provider.dart';
import 'models/chat_message.dart';

class LocalAIProvider implements AIProvider {
  static const MethodChannel _channel = MethodChannel(
    'com.qqbot_flutter/local_ai',
  );

  final String modelPath;
  final double temperature;
  final int maxTokens;

  String? _preparedModelPath;
  bool _ready = false;

  LocalAIProvider({
    required this.modelPath,
    this.temperature = 0.7,
    this.maxTokens = 512,
  });

  @override
  bool get isReady => _ready;

  @override
  Future<void> initialize() async {
    if (modelPath.trim().isEmpty) {
      throw StateError('请先选择本地 GGUF 模型');
    }

    final runtime = await runtimeStatus();
    if (!runtime.available) {
      throw UnsupportedError(runtime.message);
    }

    _preparedModelPath = await prepareModel(modelPath);
    _ready = true;
  }

  @override
  Stream<String> generate(List<ChatMessage> messages) async* {
    if (!_ready) {
      await initialize();
    }

    final prompt = _buildPrompt(messages);
    final result = await _channel.invokeMethod<String>('generate', {
      'modelPath': _preparedModelPath ?? modelPath,
      'prompt': prompt,
      'temperature': temperature,
      'maxTokens': maxTokens,
    });
    yield result?.trim().isNotEmpty == true ? result!.trim() : '[本地模型未返回内容]';
  }

  @override
  Future<void> dispose() async {
    await _channel.invokeMethod<void>('dispose');
    _ready = false;
  }

  static Future<LocalAIRuntimeStatus> runtimeStatus() async {
    try {
      final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'runtimeStatus',
      );
      return LocalAIRuntimeStatus.fromMap(result ?? const {});
    } on MissingPluginException {
      return const LocalAIRuntimeStatus(
        available: false,
        message: 'Android 本地 AI 通道未注册，请重新安装新版 APK',
      );
    } catch (error) {
      return LocalAIRuntimeStatus(
        available: false,
        message: '本地 AI 运行时检测失败: $error',
      );
    }
  }

  static Future<String> prepareModel(String path) async {
    final prepared = await _channel.invokeMethod<String>('prepareModel', {
      'path': path,
    });
    if (prepared == null || prepared.trim().isEmpty) {
      throw StateError('模型文件准备失败，未返回可读取路径');
    }
    return prepared;
  }

  String _buildPrompt(List<ChatMessage> messages) {
    final buffer = StringBuffer();
    for (final message in messages) {
      final role = switch (message.role) {
        'system' => 'System',
        'assistant' => 'Assistant',
        _ => 'User',
      };
      buffer.writeln('$role: ${message.content}');
    }
    buffer.write('Assistant: ');
    return buffer.toString();
  }
}

class LocalAIRuntimeStatus {
  final bool available;
  final String message;

  const LocalAIRuntimeStatus({
    required this.available,
    required this.message,
  });

  factory LocalAIRuntimeStatus.fromMap(Map<dynamic, dynamic> map) {
    return LocalAIRuntimeStatus(
      available: map['available'] == true,
      message: map['message']?.toString() ?? '未知运行时状态',
    );
  }
}
