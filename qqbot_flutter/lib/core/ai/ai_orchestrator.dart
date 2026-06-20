import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../ai/ai_provider.dart';
import '../ai/cloud_ai_provider.dart';
import '../ai/local_ai_provider.dart';
import '../ai/models/ai_config.dart';
import '../ai/models/chat_message.dart';

/// Orchestrates AI providers - routes requests to cloud or local
class AIOrchestrator extends ChangeNotifier {
  AIProvider? _currentProvider;
  bool _isInitialized = false;
  String _lastError = '';

  AIProvider? get currentProvider => _currentProvider;
  bool get isInitialized => _isInitialized;
  bool get isReady => _currentProvider?.isReady ?? false;
  String get lastError => _lastError;

  Future<void> initialize(AIProvider provider) async {
    try {
      _lastError = '';
      await provider.initialize();
      _currentProvider = provider;
      _isInitialized = true;
      notifyListeners();
    } catch (e) {
      _lastError = e.toString();
      _isInitialized = false;
      notifyListeners();
      rethrow;
    }
  }

  Stream<String> generateResponse(List<ChatMessage> messages) {
    if (_currentProvider == null || !_isInitialized) {
      return Stream.value('[AI 未初始化，请先配置 AI 提供商]');
    }
    return _currentProvider!.generate(messages);
  }

  Future<void> switchToCloud(AIProviderConfig config) async {
    await resetProvider();
    final provider = CloudAIProvider(config: config);
    await initialize(provider);
  }

  Future<void> switchToLocal(
    String modelPath, {
    double temperature = 0.7,
    int maxTokens = 512,
  }) async {
    await resetProvider();
    final provider = LocalAIProvider(
      modelPath: modelPath,
      temperature: temperature,
      maxTokens: maxTokens,
    );
    await initialize(provider);
  }

  Future<void> resetProvider() async {
    await _currentProvider?.dispose();
    _currentProvider = null;
    _isInitialized = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _currentProvider?.dispose();
    _currentProvider = null;
    _isInitialized = false;
    super.dispose();
  }
}

final aiOrchestratorProvider = ChangeNotifierProvider<AIOrchestrator>((ref) {
  return AIOrchestrator();
});
