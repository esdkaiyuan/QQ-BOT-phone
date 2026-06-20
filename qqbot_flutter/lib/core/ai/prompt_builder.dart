import 'models/chat_message.dart';

/// Builds prompts from conversation history for AI models
class PromptBuilder {
  final String systemPrompt;

  PromptBuilder({this.systemPrompt = ''});

  /// Build messages list for OpenAI-compatible API
  List<Map<String, String>> buildMessages({
    required String userInput,
    List<ChatMessage>? history,
    int maxHistory = 10,
  }) {
    final messages = <Map<String, String>>[];

    // Add system prompt
    if (systemPrompt.isNotEmpty) {
      messages.add({'role': 'system', 'content': systemPrompt});
    }

    // Add conversation history (most recent first, limited)
    if (history != null && history.isNotEmpty) {
      final recent = history.length > maxHistory
          ? history.sublist(history.length - maxHistory)
          : history;

      for (final msg in recent) {
        if (msg.role != 'system') {
          messages.add({'role': msg.role, 'content': msg.content});
        }
      }
    }

    // Add current user message
    messages.add({'role': 'user', 'content': userInput});

    return messages;
  }

  /// Build a simple single-turn prompt for local models
  String buildSingleTurnPrompt({
    required String userInput,
    String? context,
  }) {
    final buffer = StringBuffer();

    if (systemPrompt.isNotEmpty) {
      buffer.write('$systemPrompt\n\n');
    }

    if (context != null && context.isNotEmpty) {
      buffer.write('上下文:\n$context\n\n');
    }

    buffer.write('用户: $userInput\n助手: ');

    return buffer.toString();
  }
}
