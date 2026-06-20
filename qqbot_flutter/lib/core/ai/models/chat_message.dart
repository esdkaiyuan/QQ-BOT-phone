class ChatMessage {
  final String id;

  final String role; // 'user' | 'assistant' | 'system'

  final String content;

  final DateTime timestamp;

  final String? groupId;

  final String? senderId;

  ChatMessage({
    String? id,
    required this.role,
    required this.content,
    DateTime? timestamp,
    this.groupId,
    this.senderId,
  })  : id = id ?? '$timestamp.${content.hashCode}',
        timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'role': role,
        'content': content,
        'timestamp': timestamp.toIso8601String(),
        'groupId': groupId,
        'senderId': senderId,
      };

  factory ChatMessage.fromMap(Map<String, dynamic> map) => ChatMessage(
        id: map['id']?.toString(),
        role: map['role']?.toString() ?? 'user',
        content: map['content']?.toString() ?? '',
        timestamp: DateTime.tryParse(map['timestamp']?.toString() ?? '') ??
            DateTime.now(),
        groupId: map['groupId']?.toString(),
        senderId: map['senderId']?.toString(),
      );
}
