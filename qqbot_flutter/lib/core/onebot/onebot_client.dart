import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:web_socket_channel/web_socket_channel.dart';

import 'models/onebot_event.dart';

enum OneBotConnectionStatus { disconnected, connecting, connected, error }

class OneBotClient {
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  HttpServer? _server;
  final _events = StreamController<OneBotEvent>.broadcast();
  final _status = StreamController<OneBotConnectionStatus>.broadcast();

  Stream<OneBotEvent> get eventStream => _events.stream;
  Stream<OneBotConnectionStatus> get statusStream => _status.stream;

  Future<void> connect(String wsUrl, {String accessToken = ''}) async {
    await disconnect();
    _status.add(OneBotConnectionStatus.connecting);

    try {
      _channel = WebSocketChannel.connect(
        _withAccessToken(wsUrl, accessToken),
      );
      await _channel!.ready;
      _status.add(OneBotConnectionStatus.connected);
      _subscription = _channel!.stream.listen(
        _handleMessage,
        onError: (Object error, StackTrace stackTrace) {
          _status.add(OneBotConnectionStatus.error);
          _events.addError(error, stackTrace);
        },
        onDone: () {
          _status.add(OneBotConnectionStatus.disconnected);
        },
      );
    } catch (e, stackTrace) {
      _status.add(OneBotConnectionStatus.error);
      _events.addError(e, stackTrace);
      rethrow;
    }
  }

  Uri _withAccessToken(String wsUrl, String accessToken) {
    final uri = Uri.parse(wsUrl);
    final token = accessToken.trim();
    if (token.isEmpty || uri.queryParameters.containsKey('access_token')) {
      return uri;
    }
    return uri.replace(
      queryParameters: {
        ...uri.queryParameters,
        'access_token': token,
      },
    );
  }

  Future<void> listenReverse({
    required int port,
    String host = '0.0.0.0',
  }) async {
    await disconnect();
    _status.add(OneBotConnectionStatus.connecting);

    try {
      _server = await HttpServer.bind(host, port, shared: true);
      _status.add(OneBotConnectionStatus.connected);
      _subscription = _server!.listen(
        (request) async {
          if (!WebSocketTransformer.isUpgradeRequest(request)) {
            request.response.statusCode = HttpStatus.notFound;
            await request.response.close();
            return;
          }

          try {
            final socket = await WebSocketTransformer.upgrade(request);
            _status.add(OneBotConnectionStatus.connected);
            socket.listen(
              _handleMessage,
              onError: (Object error, StackTrace stackTrace) {
                _status.add(OneBotConnectionStatus.error);
                _events.addError(error, stackTrace);
              },
              onDone: () {
                _status.add(OneBotConnectionStatus.disconnected);
              },
            );
          } catch (e, stackTrace) {
            _status.add(OneBotConnectionStatus.error);
            _events.addError(e, stackTrace);
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          _status.add(OneBotConnectionStatus.error);
          _events.addError(error, stackTrace);
        },
      );
    } catch (e, stackTrace) {
      _status.add(OneBotConnectionStatus.error);
      _events.addError(e, stackTrace);
      rethrow;
    }
  }

  void _handleMessage(dynamic data) {
    try {
      final decoded = jsonDecode(data.toString());
      if (decoded is! Map<String, dynamic>) return;
      if (decoded.containsKey('status') && decoded.containsKey('retcode')) {
        return;
      }
      _events.add(OneBotEvent.fromJson(decoded));
    } catch (e, stackTrace) {
      _events.addError(e, stackTrace);
    }
  }

  Future<void> disconnect() async {
    await _subscription?.cancel();
    _subscription = null;
    await _channel?.sink.close();
    _channel = null;
    await _server?.close(force: true);
    _server = null;
    _status.add(OneBotConnectionStatus.disconnected);
  }

  Future<void> dispose() async {
    await disconnect();
    await _events.close();
    await _status.close();
  }
}
