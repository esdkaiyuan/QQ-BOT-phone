import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ai/models/chat_message.dart';

class ChatHistoryStore extends ChangeNotifier {
  final List<ChatMessage> _messages = [];

  List<ChatMessage> get messages => List.unmodifiable(_messages);

  Future<void> init() async {
    notifyListeners();
  }

  Future<void> addMessage(ChatMessage message) async {
    _messages.add(message);
    if (_messages.length > 200) {
      _messages.removeRange(0, _messages.length - 200);
    }
    notifyListeners();
  }

  List<ChatMessage> getMessages(String? groupId, {String? senderId, int limit = 10}) {
    final scoped = _messages.where((message) {
      if (groupId != null) return message.groupId == groupId;
      if (senderId != null) {
        return message.groupId == null && message.senderId == senderId;
      }
      return true;
    }).toList();

    if (scoped.length <= limit) return scoped;
    return scoped.sublist(scoped.length - limit);
  }

  Future<void> clear() async {
    _messages.clear();
    notifyListeners();
  }
}

final chatHistoryStoreProvider = ChangeNotifierProvider<ChatHistoryStore>((ref) {
  return ChatHistoryStore();
});
