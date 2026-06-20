import '../models/onebot_event.dart';

/// CQ Code Parser
/// Parses OneBot CQ codes from message strings
class CQCodeParser {
  /// Parse a raw message string into segments
  static List<CQCode> parse(String message) {
    final segments = <CQCode>[];
    final regex = RegExp(r'\[CQ:([^,\]]+)(?:,([^\]]*))?\]');

    int lastEnd = 0;
    for (final match in regex.allMatches(message)) {
      // Add text before this CQ code
      if (match.start > lastEnd) {
        final text = message.substring(lastEnd, match.start);
        if (text.isNotEmpty) {
          segments.add(CQCode(type: 'text', data: {'text': text}));
        }
      }

      // Parse CQ code
      final type = match.group(1)!;
      final paramsStr = match.group(2) ?? '';
      final params = _parseParams(paramsStr);
      segments.add(CQCode(type: type, data: params));

      lastEnd = match.end;
    }

    // Add remaining text
    if (lastEnd < message.length) {
      final text = message.substring(lastEnd);
      if (text.isNotEmpty) {
        segments.add(CQCode(type: 'text', data: {'text': text}));
      }
    }

    return segments;
  }

  static Map<String, dynamic> _parseParams(String paramsStr) {
    final params = <String, dynamic>{};
    if (paramsStr.isEmpty) return params;

    final regex = RegExp(r'(\w+)=([^,]+)');
    for (final match in regex.allMatches(paramsStr)) {
      params[match.group(1)!] = match.group(2)!;
    }

    return params;
  }

  /// Check if message contains @bot
  static bool containsAtBot(String message, String botQQ) {
    final segments = parse(message);
    for (final seg in segments) {
      if (seg.type == 'at' && seg.data['qq'] == botQQ) {
        return true;
      }
    }
    return false;
  }

  /// Extract plain text from message
  static String extractText(String message) {
    final segments = parse(message);
    return segments
        .where((s) => s.type == 'text')
        .map((s) => s.data['text'] ?? '')
        .join();
  }
}
