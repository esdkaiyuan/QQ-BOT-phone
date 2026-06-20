import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'models/ai_config.dart';
import 'models/chat_message.dart';

final aiConfigProvider = StateNotifierProvider<AIConfigNotifier, AIProviderConfig>((ref) {
  return AIConfigNotifier();
});

abstract class AIProvider {
  Future<void> initialize();
  Future<void> dispose();
  Stream<String> generate(List<ChatMessage> messages);
  bool get isReady;
}

class AIConfigNotifier extends StateNotifier<AIProviderConfig> {
  static const String _fileName = 'ai_config.json';

  AIConfigNotifier() : super(AIProviderConfig()) {
    unawaited(_load());
  }

  void setProviderType(String type) => _set(AIProviderConfig(
        providerType: type,
        apiUrl: state.apiUrl,
        apiKey: state.apiKey,
        modelName: state.modelName,
        systemPrompt: state.systemPrompt,
        temperature: state.temperature,
        maxTokens: state.maxTokens,
        localModelPath: state.localModelPath,
      ));

  void setApiUrl(String url) => _set(AIProviderConfig(
        providerType: state.providerType,
        apiUrl: url,
        apiKey: state.apiKey,
        modelName: state.modelName,
        systemPrompt: state.systemPrompt,
        temperature: state.temperature,
        maxTokens: state.maxTokens,
        localModelPath: state.localModelPath,
      ));

  void setApiKey(String key) => _set(AIProviderConfig(
        providerType: state.providerType,
        apiUrl: state.apiUrl,
        apiKey: key,
        modelName: state.modelName,
        systemPrompt: state.systemPrompt,
        temperature: state.temperature,
        maxTokens: state.maxTokens,
        localModelPath: state.localModelPath,
      ));

  void setModelName(String name) => _set(AIProviderConfig(
        providerType: state.providerType,
        apiUrl: state.apiUrl,
        apiKey: state.apiKey,
        modelName: name,
        systemPrompt: state.systemPrompt,
        temperature: state.temperature,
        maxTokens: state.maxTokens,
        localModelPath: state.localModelPath,
      ));

  void setSystemPrompt(String prompt) => _set(AIProviderConfig(
        providerType: state.providerType,
        apiUrl: state.apiUrl,
        apiKey: state.apiKey,
        modelName: state.modelName,
        systemPrompt: prompt,
        temperature: state.temperature,
        maxTokens: state.maxTokens,
        localModelPath: state.localModelPath,
      ));

  void setTemperature(double temp) => _set(AIProviderConfig(
        providerType: state.providerType,
        apiUrl: state.apiUrl,
        apiKey: state.apiKey,
        modelName: state.modelName,
        systemPrompt: state.systemPrompt,
        temperature: temp,
        maxTokens: state.maxTokens,
        localModelPath: state.localModelPath,
      ));

  void setMaxTokens(int tokens) => _set(AIProviderConfig(
        providerType: state.providerType,
        apiUrl: state.apiUrl,
        apiKey: state.apiKey,
        modelName: state.modelName,
        systemPrompt: state.systemPrompt,
        temperature: state.temperature,
        maxTokens: tokens,
        localModelPath: state.localModelPath,
      ));

  void setLocalModelPath(String? path) => _set(AIProviderConfig(
        providerType: state.providerType,
        apiUrl: state.apiUrl,
        apiKey: state.apiKey,
        modelName: state.modelName,
        systemPrompt: state.systemPrompt,
        temperature: state.temperature,
        maxTokens: state.maxTokens,
        localModelPath: path,
      ));

  void selectLocalModel(String path, {String? name}) => _set(AIProviderConfig(
        providerType: 'local',
        apiUrl: state.apiUrl,
        apiKey: state.apiKey,
        modelName: name ?? state.modelName,
        systemPrompt: state.systemPrompt,
        temperature: state.temperature,
        maxTokens: state.maxTokens,
        localModelPath: path,
      ));

  void _set(AIProviderConfig config) {
    state = config;
    unawaited(_save());
  }

  Future<void> _load() async {
    try {
      final file = await _configFile();
      if (!await file.exists()) return;
      final text = await file.readAsString();
      if (text.trim().isEmpty) return;
      state = AIProviderConfig.fromJson(jsonDecode(text));
    } catch (_) {
      state = AIProviderConfig();
    }
  }

  Future<void> _save() async {
    final file = await _configFile();
    await file.parent.create(recursive: true);
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(state.toJson()),
    );
  }

  Future<File> _configFile() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}${Platform.pathSeparator}$_fileName');
  }
}
