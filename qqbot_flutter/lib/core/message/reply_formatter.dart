/// Formats AI responses for QQ messages
class ReplyFormatter {
  /// Format AI response for QQ group message
  static String formatForGroup({
    required String response,
    required String senderName,
  }) {
    // Truncate if too long (QQ message limit ~4KB)
    final maxLength = 4000;
    if (response.length > maxLength) {
      response = response.substring(0, maxLength - 3) + '...';
    }
    return response;
  }

  /// Format AI response for private message
  static String formatForPrivate(String response) {
    final maxLength = 4000;
    if (response.length > maxLength) {
      response = response.substring(0, maxLength - 3) + '...';
    }
    return response;
  }

  /// Escape CQ special characters
  static String escapeCQ(String text) {
    return text.replaceAll('&', '&amp;').replaceAll('[', '&#91;').replaceAll(']', '&#93;');
  }

  /// Convert markdown bold to QQ text format
  static String formatMarkdown(String text) {
    return text
        .replaceAll(RegExp(r'\*\*(.+?)\*\*'), r'[$1]')
        .replaceAll(RegExp(r'\*(.+?)\*'), r'$1');
  }

  /// Build reply with sender mention
  static String buildReply({
    required String senderName,
    required String response,
  }) {
    return '@$senderName $response';
  }
}
