import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/ai/ai_provider.dart';
import '../../core/ai/ai_orchestrator.dart';
import '../../core/ai/models/chat_message.dart';
import '../../data/storage/chat_history_store.dart';

final chatProvider = StateNotifierProvider<ChatNotifier, List<ChatMessage>>((ref) {
  return ChatNotifier(ref.watch(chatHistoryStoreProvider));
});

class ChatNotifier extends StateNotifier<List<ChatMessage>> {
  final ChatHistoryStore _historyStore;
  bool _isGenerating = false;

  ChatNotifier(this._historyStore) : super([]) {
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    // Load from store on init
  }

  bool get isGenerating => _isGenerating;

  Future<void> sendMessage(String content, WidgetRef ref) async {
    if (content.trim().isEmpty || _isGenerating) return;

    // Add user message
    final userMsg = ChatMessage(role: 'user', content: content.trim());
    state = [...state, userMsg];
    await _historyStore.addMessage(userMsg);
    _isGenerating = true;

    try {
      // Get AI response stream
      final orchestrator = ref.read(aiOrchestratorProvider);
      final responseStream = orchestrator.generateResponse(state);

      String fullResponse = '';
      await for (final token in responseStream) {
        fullResponse += token;

        // Update state with partial response
        final assistantMsg = ChatMessage(role: 'assistant', content: fullResponse);
        final newState = [...state];
        if (newState.isNotEmpty && newState.last.role == 'assistant') {
          newState[newState.length - 1] = assistantMsg;
        } else {
          newState.add(assistantMsg);
        }
        state = newState;
      }

      // Save complete response
      if (fullResponse.isNotEmpty) {
        final assistantMsg = ChatMessage(role: 'assistant', content: fullResponse);
        await _historyStore.addMessage(assistantMsg);
      }
    } catch (e) {
      final errorMsg = ChatMessage(
        role: 'assistant',
        content: '[错误: $e]',
      );
      state = [...state, errorMsg];
    } finally {
      _isGenerating = false;
    }
  }

  Future<void> clear() async {
    state = [];
    await _historyStore.clear();
  }
}
