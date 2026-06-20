import 'dart:convert';

enum PostType { message, notice, request, meta_event }

enum MessageType { private, group }

enum MessageSubType {
  // Private
  friend,
  groupSelf,
  other,
  // Group
  normal,
  anonymous,
  notice,
}

enum NoticeType {
  groupUpload,
  groupAdmin,
  groupDecrease,
  groupIncrease,
  groupBan,
  friendAdd
}

enum RequestType { friend, group }

enum MetaEventType { lifeCycle, heartbeat }

class OneBotEvent {
  final String postType;
  final String? messageType;
  final String? subType;
  final String? noticeType;
  final String? requestType;
  final String? metaEventType;
  final int? time;
  final int? selfId;
  final int? userId;
  final int? groupId;
  final String? message;
  final List<CQCode>? messageSegments;
  final int? targetId;
  final int? operatorId;
  final String? rawMessage;
  final String? font;
  final int? messageId;
  final String? rawEvent;

  OneBotEvent({
    required this.postType,
    this.messageType,
    this.subType,
    this.noticeType,
    this.requestType,
    this.metaEventType,
    this.time,
    this.selfId,
    this.userId,
    this.groupId,
    this.message,
    this.messageSegments,
    this.targetId,
    this.operatorId,
    this.rawMessage,
    this.font,
    this.messageId,
    this.rawEvent,
  });

  factory OneBotEvent.fromJson(Map<String, dynamic> json) {
    final segments =
        json['message'] != null ? _parseMessageSegments(json['message']) : null;

    return OneBotEvent(
      postType: json['post_type'] ?? 'unknown',
      messageType: json['message_type'],
      subType: json['sub_type'],
      noticeType: json['notice_type'],
      requestType: json['request_type'],
      metaEventType: json['meta_event_type'],
      time: json['time'],
      selfId: json['self_id'],
      userId: json['user_id'],
      groupId: json['group_id'],
      message: json['message']?.toString(),
      messageSegments: segments,
      targetId: json['target_id'],
      operatorId: json['operator_id'],
      rawMessage: json['raw_message'],
      font: json['font']?.toString(),
      messageId: json['message_id'],
      rawEvent: json.toString(),
    );
  }

  static List<CQCode> _parseMessageSegments(dynamic message) {
    if (message is String) {
      try {
        final decoded = jsonDecode(message);
        if (decoded is List) {
          message = decoded;
        } else {
          return _parseCQString(message);
        }
      } catch (e) {
        return _parseCQString(message);
      }
    }
    if (message is List) {
      return message
          .whereType<Map>()
          .map((seg) => CQCode.fromJson(Map<String, dynamic>.from(seg)))
          .toList();
    }
    return [];
  }

  static List<CQCode> _parseCQString(String message) {
    final segments = <CQCode>[];
    final regex = RegExp(r'\[CQ:([^,\]]+)(?:,([^\]]*))?\]');
    var lastEnd = 0;

    for (final match in regex.allMatches(message)) {
      if (match.start > lastEnd) {
        final text = message.substring(lastEnd, match.start);
        if (text.isNotEmpty) {
          segments.add(CQCode(type: 'text', data: {'text': text}));
        }
      }

      final type = match.group(1) ?? '';
      final params = <String, dynamic>{};
      final paramsText = match.group(2) ?? '';
      for (final param in paramsText.split(',')) {
        final index = param.indexOf('=');
        if (index > 0) {
          params[param.substring(0, index)] = param.substring(index + 1);
        }
      }
      segments.add(CQCode(type: type, data: params));
      lastEnd = match.end;
    }

    if (lastEnd < message.length) {
      final text = message.substring(lastEnd);
      if (text.isNotEmpty) {
        segments.add(CQCode(type: 'text', data: {'text': text}));
      }
    }

    return segments.isEmpty
        ? [
            CQCode(type: 'text', data: {'text': message})
          ]
        : segments;
  }

  PostType? get postTypeEnum {
    switch (postType) {
      case 'message':
        return PostType.message;
      case 'notice':
        return PostType.notice;
      case 'request':
        return PostType.request;
      case 'meta_event':
        return PostType.meta_event;
      default:
        return null;
    }
  }

  bool get isGroupMessage => postType == 'message' && messageType == 'group';

  bool get isPrivateMessage =>
      postType == 'message' && messageType == 'private';

  bool get isAtBot {
    if (messageSegments == null) return false;
    return messageSegments!.any(
      (seg) => seg.type == 'at' && seg.data['qq'] != null,
    );
  }

  String get plainText {
    if (messageSegments == null) return rawMessage ?? '';
    return messageSegments!
        .where((seg) => seg.type == 'text')
        .map((seg) => seg.data['text'] ?? '')
        .join();
  }

  List<String> get atUsers {
    if (messageSegments == null) return [];
    return messageSegments!
        .where((seg) => seg.type == 'at')
        .map((seg) => seg.data['qq']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toList();
  }
}

class CQCode {
  final String type;
  final Map<String, dynamic> data;

  CQCode({required this.type, required this.data});

  factory CQCode.fromJson(Map<String, dynamic> json) {
    return CQCode(
      type: json['type'] ?? '',
      data: Map<String, dynamic>.from(json['data'] ?? {}),
    );
  }

  String? get at => data['qq']?.toString();
  String? get image => data['file']?.toString();
  String? get emojiId => data['id']?.toString();

  @override
  String toString() =>
      '[CQ:$type,${data.entries.map((e) => '${e.key}=${e.value}').join(',')}]';
}
