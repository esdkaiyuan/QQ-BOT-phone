import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:qqbot_flutter/core/onebot/embedded_onebot_server.dart';

void main() {
  late EmbeddedOneBotServer server;

  setUp(() {
    server = EmbeddedOneBotServer();
  });

  tearDown(() async {
    await server.stop();
  });

  test('serves OneBot status and login info on localhost', () async {
    await server.start(httpPort: 0, wsPort: 0, selfId: 123456);

    final status = await _post(server.httpUrl, 'get_status');
    final login = await _post(server.httpUrl, 'get_login_info');

    expect(status['status'], 'ok');
    expect(status['retcode'], 0);
    expect(status['data']['online'], true);
    expect(login['data']['user_id'], 123456);
  });

  test('broadcasts QQ notification as a OneBot message event', () async {
    await server.start(httpPort: 0, wsPort: 0, selfId: 123456);
    final socket = await WebSocket.connect(server.wsUrl);
    final events = <Map<String, dynamic>>[];
    socket.listen((data) {
      events.add(Map<String, dynamic>.from(jsonDecode(data.toString())));
    });
    await Future<void>.delayed(const Duration(milliseconds: 20));

    server.publishQQNotification(
      id: 'notification-1',
      title: '测试好友',
      text: '你好',
      packageName: 'com.tencent.mobileqq',
    );

    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(events, hasLength(1));
    expect(events.single['post_type'], 'message');
    expect(events.single['message_type'], 'private');
    expect(events.single['raw_message'], '你好');
    expect(events.single['sender']['nickname'], '测试好友');
    await socket.close();
  });

  test('send_private_msg returns a clear failure without reply callback',
      () async {
    await server.start(httpPort: 0, wsPort: 0, selfId: 123456);

    final response = await _post(
      server.httpUrl,
      'send_private_msg',
      {'user_id': 1, 'message': 'hi'},
    );

    expect(response['status'], 'failed');
    expect(response['retcode'], isNot(0));
    expect(response['wording'], contains('快捷回复'));
  });
}

Future<Map<String, dynamic>> _post(
  String baseUrl,
  String action, [
  Map<String, dynamic> params = const {},
]) async {
  final client = HttpClient();
  try {
    final request = await client.postUrl(Uri.parse('$baseUrl/$action'));
    request.headers.contentType = ContentType.json;
    request.write(jsonEncode(params));
    final response = await request.close();
    final body = await utf8.decodeStream(response);
    return Map<String, dynamic>.from(jsonDecode(body));
  } finally {
    client.close(force: true);
  }
}
