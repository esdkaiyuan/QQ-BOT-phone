import 'dart:convert';

import 'package:http/http.dart' as http;

class OneBotApi {
  final String baseUrl;
  final String accessToken;
  final http.Client _client;

  OneBotApi({
    required String baseUrl,
    this.accessToken = '',
    http.Client? client,
  })  : baseUrl = _normalizeBaseUrl(baseUrl),
        _client = client ?? http.Client();

  bool get hasBaseUrl => baseUrl.trim().isNotEmpty;

  Future<OneBotApiResponse> sendGroupMessage(int groupId, String message) {
    return _call('send_group_msg', {
      'group_id': groupId,
      'message': message,
    });
  }

  Future<OneBotApiResponse> sendPrivateMessage(int userId, String message) {
    return _call('send_private_msg', {
      'user_id': userId,
      'message': message,
    });
  }

  Future<OneBotApiResponse> getStatus() {
    return _call('get_status', const {});
  }

  Future<OneBotApiResponse> getLoginInfo() {
    return _call('get_login_info', const {});
  }

  Future<OneBotApiResponse> getGroupList() {
    return _call('get_group_list', const {});
  }

  Future<OneBotApiResponse> _call(
    String action,
    Map<String, dynamic> params,
  ) async {
    if (!hasBaseUrl) {
      throw StateError('OneBot HTTP 地址为空');
    }

    final response = await _client
        .post(
          Uri.parse('$baseUrl/$action'),
          headers: {
            'Content-Type': 'application/json',
            if (accessToken.trim().isNotEmpty)
              'Authorization': 'Bearer ${accessToken.trim()}',
          },
          body: jsonEncode(params),
        )
        .timeout(const Duration(seconds: 12));

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw StateError('OneBot API returned non-object response');
    }

    final result = OneBotApiResponse.fromJson(decoded);
    if (response.statusCode >= 400 || !result.isOk) {
      throw StateError(result.message ?? 'OneBot API $action failed');
    }
    return result;
  }

  void close() {
    _client.close();
  }

  static String _normalizeBaseUrl(String value) {
    final trimmed = value.trim();
    if (trimmed.endsWith('/')) return trimmed.substring(0, trimmed.length - 1);
    return trimmed;
  }
}

class OneBotApiResponse {
  final String status;
  final int retcode;
  final String? message;
  final dynamic data;

  OneBotApiResponse({
    required this.status,
    required this.retcode,
    this.message,
    this.data,
  });

  bool get isOk => status == 'ok' && retcode == 0;

  factory OneBotApiResponse.fromJson(Map<String, dynamic> json) {
    return OneBotApiResponse(
      status: json['status']?.toString() ?? 'unknown',
      retcode: json['retcode'] is int ? json['retcode'] as int : -1,
      message: json['msg']?.toString() ?? json['wording']?.toString(),
      data: json['data'],
    );
  }
}
