import '../ai/ai_orchestrator.dart';
import '../ai/models/chat_message.dart';
import '../onebot/models/onebot_event.dart';
import 'message_filter.dart';
import '../../data/storage/chat_history_store.dart';

/// Routes incoming messages to the AI system
class MessageRouter {
  MessageFilter filter;
  final AIOrchestrator aiOrchestrator;
  final ChatHistoryStore chatHistory;
  final Future<void> Function(MessageContext context, String message) sendReply;

  MessageRouter({
    required this.filter,
    required this.aiOrchestrator,
    required this.chatHistory,
    required this.sendReply,
  });

  /// Process an incoming OneBot event
  Future<bool> processEvent(OneBotEvent event) async {
    if (!filter.shouldRespond(event)) return false;

    final text = filter.extractText(event);
    if (text.isEmpty) return false;

    final context = filter.extractContext(event);

    // Add user message to history
    final userMsg = ChatMessage(
      role: 'user',
      content: text,
      groupId: context.groupId,
      senderId: context.senderId,
    );
    await chatHistory.addMessage(userMsg);

    // Get conversation context
    final history = chatHistory.getMessages(
      context.groupId,
      senderId: context.senderId,
      limit: 10,
    );

    // Generate AI response
    final responseStream = aiOrchestrator.generateResponse(history);

    String fullResponse = '';
    await for (final token in responseStream) {
      fullResponse += token;
    }

    if (fullResponse.isEmpty) return false;

    // Add assistant message to history
    final assistantMsg = ChatMessage(
      role: 'assistant',
      content: fullResponse,
      groupId: context.groupId,
      senderId: 'bot',
    );
    await chatHistory.addMessage(assistantMsg);

    await sendReply(context, fullResponse);
    return true;
  }
}
