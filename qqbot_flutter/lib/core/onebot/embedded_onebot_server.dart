import 'dart:async';
import 'dart:convert';
import 'dart:io';

typedef EmbeddedOneBotReply = Future<bool> Function(String id, String message);

class EmbeddedOneBotServer {
  HttpServer? _httpServer;
  HttpServer? _wsServer;
  final Set<WebSocket> _sockets = <WebSocket>{};
  final Map<String, String> _latestReplyTargets = <String, String>{};
  EmbeddedOneBotReply? onReply;
  int _selfId = 0;
  int _messageSeq = 0;

  bool get isRunning => _httpServer != null && _wsServer != null;
  int get httpPort => _httpServer?.port ?? 0;
  int get wsPort => _wsServer?.port ?? 0;
  int get selfId => _selfId;
  String get httpUrl => 'http://127.0.0.1:$httpPort';
  String get wsUrl => 'ws://127.0.0.1:$wsPort/onebot/v11/ws';

  Future<void> start({
    int httpPort = 5700,
    int wsPort = 3001,
    int selfId = 0,
  }) async {
    if (isRunning) return;
    _selfId = selfId;
    _httpServer = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      httpPort,
      shared: true,
    );
    _wsServer = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      wsPort,
      shared: true,
    );
    unawaited(_serveHttp(_httpServer!));
    unawaited(_serveWs(_wsServer!));
  }

  Future<void> stop() async {
    for (final socket in List<WebSocket>.from(_sockets)) {
      await socket.close();
    }
    _sockets.clear();
    await _httpServer?.close(force: true);
    await _wsServer?.close(force: true);
    _httpServer = null;
    _wsServer = null;
    _latestReplyTargets.clear();
  }

  void publishQQNotification({
    required String id,
    required String title,
    required String text,
    required String packageName,
  }) {
    if (text.trim().isEmpty) return;
    final userId = _stableId(title.isEmpty ? packageName : title);
    _latestReplyTargets[userId.toString()] = id;
    final event = <String, dynamic>{
      'time': DateTime.now().millisecondsSinceEpoch ~/ 1000,
      'self_id': _selfId,
      'post_type': 'message',
      'message_type': 'private',
      'sub_type': 'friend',
      'message_id': ++_messageSeq,
      'user_id': userId,
      'message': text,
      'raw_message': text,
      'font': 0,
      'sender': {
        'user_id': userId,
        'nickname': title.isEmpty ? 'QQ 通知' : title,
        'card': '',
      },
      'anonymous': null,
    };
    _broadcast(event);
  }

  Future<void> _serveHttp(HttpServer server) async {
    await for (final request in server) {
      await _handleHttp(request);
    }
  }

  Future<void> _serveWs(HttpServer server) async {
    await for (final request in server) {
      if (!WebSocketTransformer.isUpgradeRequest(request)) {
        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
        continue;
      }

      final socket = await WebSocketTransformer.upgrade(request);
      _sockets.add(socket);
      socket.listen(
        (_) {},
        onDone: () => _sockets.remove(socket),
        onError: (_) => _sockets.remove(socket),
        cancelOnError: true,
      );
    }
  }

  Future<void> _handleHttp(HttpRequest request) async {
    if (request.method != 'POST' && request.method != 'GET') {
      await _writeJson(request, HttpStatus.methodNotAllowed, _failed('不支持的方法'));
      return;
    }

    final action = request.uri.pathSegments.isEmpty
        ? ''
        : request.uri.pathSegments.last.trim();
    final params = await _readParams(request);

    switch (action) {
      case 'get_status':
        await _writeJson(
            request,
            HttpStatus.ok,
            _ok({
              'online': true,
              'good': true,
              'stat': {'packet_received': _messageSeq},
            }));
        return;
      case 'get_login_info':
        await _writeJson(
            request,
            HttpStatus.ok,
            _ok({
              'user_id': _selfId,
              'nickname': '手机 QQ',
            }));
        return;
      case 'get_group_list':
        await _writeJson(request, HttpStatus.ok, _ok(<dynamic>[]));
        return;
      case 'send_private_msg':
      case 'send_group_msg':
      case 'send_msg':
        await _sendMessage(request, params);
        return;
      default:
        await _writeJson(
            request, HttpStatus.notFound, _failed('不支持的 OneBot 动作: $action'));
    }
  }

  Future<void> _sendMessage(
    HttpRequest request,
    Map<String, dynamic> params,
  ) async {
    final message = params['message']?.toString() ?? '';
    final target = (params['user_id'] ?? params['group_id'])?.toString() ?? '';
    final id = _latestReplyTargets[target] ??
        (_latestReplyTargets.length == 1
            ? _latestReplyTargets.values.single
            : null);
    if (id == null || message.trim().isEmpty || onReply == null) {
      await _writeJson(request, HttpStatus.ok, _failed('当前没有可用的 QQ 通知快捷回复目标'));
      return;
    }

    final sent = await onReply!(id, message);
    if (!sent) {
      await _writeJson(request, HttpStatus.ok, _failed('QQ 通知没有可用的快捷回复动作'));
      return;
    }
    await _writeJson(
        request, HttpStatus.ok, _ok({'message_id': ++_messageSeq}));
  }

  Future<Map<String, dynamic>> _readParams(HttpRequest request) async {
    if (request.method == 'GET') {
      return Map<String, dynamic>.from(request.uri.queryParameters);
    }
    final body = await utf8.decodeStream(request);
    if (body.trim().isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(body);
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    return <String, dynamic>{};
  }

  Future<void> _writeJson(
    HttpRequest request,
    int statusCode,
    Map<String, dynamic> data,
  ) async {
    request.response.statusCode = statusCode;
    request.response.headers.contentType = ContentType.json;
    request.response.write(jsonEncode(data));
    await request.response.close();
  }

  Map<String, dynamic> _ok(dynamic data) => {
        'status': 'ok',
        'retcode': 0,
        'data': data,
      };

  Map<String, dynamic> _failed(String wording) => {
        'status': 'failed',
        'retcode': 1400,
        'msg': wording,
        'wording': wording,
        'data': null,
      };

  void _broadcast(Map<String, dynamic> event) {
    final encoded = jsonEncode(event);
    for (final socket in List<WebSocket>.from(_sockets)) {
      socket.add(encoded);
    }
  }

  int _stableId(String value) {
    var hash = 0;
    for (final codeUnit in value.codeUnits) {
      hash = 0x1fffffff & (hash + codeUnit);
      hash = 0x1fffffff & (hash + ((0x0007ffff & hash) << 10));
      hash ^= hash >> 6;
    }
    hash = 0x1fffffff & (hash + ((0x03ffffff & hash) << 3));
    hash ^= hash >> 11;
    hash = 0x1fffffff & (hash + ((0x00003fff & hash) << 15));
    return hash == 0 ? 10000 : hash;
  }
}
