import 'package:flutter/foundation.dart';
import '../ai/models/chat_message.dart';

/// Manages conversation context per group/user
class ContextManager extends ChangeNotifier {
  final Map<String, List<ChatMessage>> _contexts = {};
  static const int _maxContextSize = 20;

  /// Get or create context for a group
  List<ChatMessage> getContext(String groupId) {
    return _contexts[groupId] ?? [];
  }

  /// Add a message to a group's context
  void addMessage(String groupId, ChatMessage message) {
    _contexts.putIfAbsent(groupId, () => []);
    _contexts[groupId]!.add(message);

    // Trim context if too large
    if (_contexts[groupId]!.length > _maxContextSize) {
      _contexts[groupId] = _contexts[groupId]!.sublist(_contexts[groupId]!.length - _maxContextSize);
    }
    notifyListeners();
  }

  /// Clear context for a specific group
  void clearContext(String groupId) {
    _contexts.remove(groupId);
    notifyListeners();
  }

  /// Clear all contexts
  void clearAll() {
    _contexts.clear();
    notifyListeners();
  }

  /// Build context string for prompt
  String buildContextString(String groupId, {int maxMessages = 5}) {
    final context = getContext(groupId);
    if (context.isEmpty) return '';

    final recent = context.length > maxMessages
        ? context.sublist(context.length - maxMessages)
        : context;

    return recent.map((m) {
      final prefix = m.role == 'user' ? '用户' : '助手';
      return '$prefix: ${m.content}';
    }).join('\n');
  }
}
