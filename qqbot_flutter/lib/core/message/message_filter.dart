import '../../core/onebot/models/onebot_event.dart';

/// Filters OneBot events based on configured rules
class MessageFilter {
  final String botQQ;
  final bool respondToPrivate;
  final bool respondToGroup;

  MessageFilter({
    required this.botQQ,
    this.respondToPrivate = false,
    this.respondToGroup = true,
  });

  /// Check if an event should trigger AI response
  bool shouldRespond(OneBotEvent event) {
    if (event.postType != 'message') return false;

    if (event.isPrivateMessage) return respondToPrivate;

    if (event.isGroupMessage) {
      if (!respondToGroup) return false;
      if (botQQ.isEmpty) return false;
      return event.atUsers.contains(botQQ) ||
          (event.rawMessage ?? event.message ?? '').contains('@$botQQ');
    }

    return false;
  }

  /// Extract clean text from message (remove CQ codes)
  String extractText(OneBotEvent event) {
    return event.plainText
        .replaceAll('@$botQQ', '')
        .replaceAll('[CQ:at,qq=$botQQ]', '')
        .trim();
  }

  /// Extract context info from event
  MessageContext extractContext(OneBotEvent event) {
    return MessageContext(
      groupId: event.groupId?.toString(),
      senderId: event.userId?.toString(),
      senderName: 'User', // Will be enriched by getGroupMemberInfo
      messageType: event.messageType ?? 'unknown',
      rawMessage: event.rawMessage ?? '',
    );
  }
}

class MessageContext {
  final String? groupId;
  final String? senderId;
  final String senderName;
  final String messageType;
  final String rawMessage;

  MessageContext({
    this.groupId,
    this.senderId,
    this.senderName = 'User',
    required this.messageType,
    required this.rawMessage,
  });
}
