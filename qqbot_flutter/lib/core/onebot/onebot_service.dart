import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../data/models/bot_config.dart';
import '../../data/storage/chat_history_store.dart';
import '../../data/storage/config_store.dart';
import '../ai/ai_orchestrator.dart';
import '../ai/models/ai_config.dart';
import '../ai/models/chat_message.dart';
import '../message/message_filter.dart';
import '../message/msg_router.dart';
import 'embedded_onebot_server.dart';
import 'models/onebot_event.dart';
import 'onebot_api.dart';
import 'onebot_client.dart';

class BotService extends ChangeNotifier {
  static const MethodChannel _backgroundChannel = MethodChannel(
    'com.qqbot_flutter/background_service',
  );

  final OneBotClient oneBotClient;
  final MessageRouter messageRouter;
  final AIOrchestrator aiOrchestrator;
  final ConfigStore configStore;
  final ChatHistoryStore chatHistory;
  final AIProviderConfig Function() readAiConfig;

  OneBotApi? _oneBotApi;
  final EmbeddedOneBotServer _embeddedOneBot = EmbeddedOneBotServer();
  bool _isRunning = false;
  String _lastError = '';
  String _lastMobileNotificationStatus = '尚未捕捉到 QQ 通知';
  int _processedCount = 0;
  int _repliedCount = 0;
  StreamSubscription<OneBotEvent>? _eventSubscription;
  Timer? _mobilePollTimer;

  BotService({
    required this.oneBotClient,
    required this.messageRouter,
    required this.aiOrchestrator,
    required this.configStore,
    required this.chatHistory,
    required this.readAiConfig,
  });

  bool get isRunning => _isRunning;
  String get lastError => _lastError;
  String get lastMobileNotificationStatus => _lastMobileNotificationStatus;
  int get processedCount => _processedCount;
  int get repliedCount => _repliedCount;
  String get statusText => _isRunning ? '运行中' : '已停止';
  bool get isEmbeddedOneBotRunning => _embeddedOneBot.isRunning;
  String get embeddedOneBotHttpUrl => _embeddedOneBot.httpUrl;
  String get embeddedOneBotWsUrl => _embeddedOneBot.wsUrl;

  bool get isConfigured {
    final config = configStore.config;
    if (!readAiConfig().isConfigured) return false;
    if (config.isMobileMode) return true;
    return config.botQQ.trim().isNotEmpty &&
        config.goCqhttpUrl.trim().isNotEmpty;
  }

  Future<void> start() async {
    if (_isRunning) return;

    try {
      final config = configStore.config;
      _validateConfig(config);
      messageRouter.filter = MessageFilter(
        botQQ: config.botQQ,
        respondToPrivate: config.respondToPrivate,
        respondToGroup: config.respondToGroup,
      );

      final aiConfig = readAiConfig();
      if (!aiConfig.isConfigured) {
        throw StateError('请先完成 AI 配置');
      }
      if (aiConfig.providerType == 'local') {
        await aiOrchestrator.switchToLocal(
          aiConfig.localModelPath!,
          temperature: aiConfig.temperature,
          maxTokens: aiConfig.maxTokens,
        );
      } else {
        await aiOrchestrator.switchToCloud(aiConfig);
      }
      await _verifyAiReady();

      _oneBotApi?.close();
      if (config.isOneBotMode) {
        _oneBotApi = OneBotApi(
          baseUrl: config.goCqhttpUrl,
          accessToken: config.oneBotAccessToken,
        );
        await _verifyOneBotLogin(config);

        _eventSubscription = oneBotClient.eventStream.listen(
          _handleEvent,
          onError: (Object error) {
            _lastError = 'OneBot 连接错误: $error';
            notifyListeners();
          },
        );

        await _connectOneBot(config);
      } else {
        await _startEmbeddedOneBot(config);
        _startMobileNotificationPolling();
      }
      await _startForegroundService();

      config.isRunning = true;
      await configStore.save();

      _isRunning = true;
      _lastError = '';
      notifyListeners();
    } catch (e) {
      _isRunning = false;
      _lastError = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> _connectOneBot(BotConfig config) async {
    if (!config.hasExplicitWebSocketUrl) {
      try {
        await oneBotClient.listenReverse(port: config.listenPort);
        return;
      } catch (error) {
        throw StateError(
          '反向 WebSocket 启动失败，端口 ${config.listenPort} 无法监听: $error',
        );
      }
    }

    try {
      await oneBotClient.connect(
        config.webSocketUrl,
        accessToken: config.oneBotAccessToken,
      );
    } catch (firstError) {
      final uri = Uri.tryParse(config.goCqhttpUrl);
      final host =
          uri?.host.isNotEmpty == true ? uri!.host : config.goCqhttpUrl;
      final fallbackUrl = 'ws://$host:${config.listenPort}';
      try {
        await oneBotClient.connect(
          fallbackUrl,
          accessToken: config.oneBotAccessToken,
        );
      } catch (fallbackError) {
        throw StateError(
          'OneBot WebSocket 连接失败。\n'
          '已尝试: ${config.webSocketUrl}\n'
          '备用: $fallbackUrl\n'
          '错误: $firstError / $fallbackError',
        );
      }
    }
  }

  Future<void> stop() async {
    await _eventSubscription?.cancel();
    _eventSubscription = null;
    _mobilePollTimer?.cancel();
    _mobilePollTimer = null;
    await _embeddedOneBot.stop();
    await oneBotClient.disconnect();
    await _stopForegroundService();
    _oneBotApi?.close();
    _oneBotApi = null;
    _isRunning = false;
    _lastError = '';

    final config = configStore.config;
    config.isRunning = false;
    await configStore.save();
    notifyListeners();
  }

  Future<void> _handleEvent(OneBotEvent event) async {
    try {
      _processedCount++;
      final replied = await messageRouter.processEvent(event);
      if (replied) _repliedCount++;
    } catch (e) {
      _lastError = '处理消息错误: ${_friendlyError(e)}';
    }
    notifyListeners();
  }

  void _startMobileNotificationPolling() {
    _mobilePollTimer?.cancel();
    _mobilePollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      unawaited(_drainMobileNotifications());
    });
    unawaited(_drainMobileNotifications());
  }

  Future<void> _drainMobileNotifications() async {
    try {
      final raw = await _backgroundChannel.invokeMethod<List<dynamic>>(
        'drainQQNotifications',
      );
      for (final item in raw ?? const []) {
        if (item is Map) {
          await _handleMobileNotification(Map<dynamic, dynamic>.from(item));
        }
      }
    } catch (error) {
      _lastError = '手机通知监听错误: $error';
      notifyListeners();
    }
  }

  Future<void> _handleMobileNotification(Map<dynamic, dynamic> item) async {
    final id = item['id']?.toString();
    final title = item['title']?.toString() ?? '';
    final text = item['text']?.toString() ?? '';
    final packageName = item['packageName']?.toString() ?? '';
    final canReply = item['canReply'] == true;
    final debugReason = item['debugReason']?.toString() ?? '';
    if (id == null || id.isEmpty || text.trim().isEmpty) return;

    _processedCount++;
    _lastMobileNotificationStatus =
        canReply ? '已捕捉到 QQ 通知，可快捷回复' : '已捕捉到 QQ 通知，但无法快捷回复';
    await chatHistory.addMessage(
      ChatMessage(
        role: 'user',
        content: title.isEmpty ? text : '$title: $text',
        senderId: title,
      ),
    );
    _embeddedOneBot.publishQQNotification(
      id: id,
      title: title,
      text: text,
      packageName: packageName,
    );
    var fullResponse = '';
    try {
      final responseStream = aiOrchestrator.generateResponse([
        ChatMessage(
          role: 'user',
          content: title.isEmpty ? text : '$title: $text',
          senderId: title,
        ),
      ]);
      await for (final token in responseStream) {
        fullResponse += token;
      }
    } catch (error) {
      _lastError = 'AI 生成失败: ${_friendlyError(error)}';
      await chatHistory.addMessage(
        ChatMessage(role: 'system', content: _lastError, senderId: 'system'),
      );
      notifyListeners();
      return;
    }
    if (fullResponse.trim().isEmpty) {
      _lastError = 'AI 没有生成回复内容';
      await chatHistory.addMessage(
        ChatMessage(role: 'system', content: _lastError, senderId: 'system'),
      );
      notifyListeners();
      return;
    }

    await chatHistory.addMessage(
      ChatMessage(
        role: 'assistant',
        content: fullResponse.trim(),
        senderId: 'bot',
      ),
    );

    final sent = await _backgroundChannel.invokeMethod<bool>(
      'replyQQNotification',
      {'id': id, 'message': fullResponse.trim()},
    );
    if (sent == true) {
      _repliedCount++;
      _lastMobileNotificationStatus =
          canReply ? 'AI 回复已通过 QQ 快捷回复发送' : 'AI 回复已交给辅助功能发送';
      if (!canReply) {
        unawaited(_pollAccessibilitySendStatus());
      }
    } else {
      final accessibilityStatus = await _accessibilityReplyStatus();
      _lastError = canReply
          ? 'QQ 快捷回复发送失败，请确认 QQ 未折叠该通知'
          : 'AI 已生成回复，但自动发送失败：$accessibilityStatus';
      await chatHistory.addMessage(
        ChatMessage(role: 'system', content: _lastError, senderId: 'system'),
      );
      _lastMobileNotificationStatus =
          debugReason.isEmpty ? _lastError : '发送失败：$debugReason';
    }
    notifyListeners();
  }

  Future<String> _accessibilityReplyStatus() async {
    try {
      final raw = await _backgroundChannel.invokeMethod<Map<dynamic, dynamic>>(
        'accessibilityReplyStatus',
      );
      final enabled = raw?['enabled'] == true;
      final message = raw?['message']?.toString();
      if (message != null && message.isNotEmpty) return message;
      return enabled ? '辅助功能发送已开启，但本次没有完成发送' : '请到配置页开启“辅助功能发送权限”';
    } catch (error) {
      return '无法读取辅助功能状态: $error';
    }
  }

  Future<void> _pollAccessibilitySendStatus() async {
    var previous = '';
    for (final delay in const [
      Duration(seconds: 1),
      Duration(seconds: 2),
      Duration(seconds: 4),
      Duration(seconds: 8),
    ]) {
      await Future<void>.delayed(delay);
      final status = await _accessibilityReplyStatus();
      _lastMobileNotificationStatus = status;
      if (status != previous) {
        await chatHistory.addMessage(
          ChatMessage(role: 'system', content: status, senderId: 'system'),
        );
        previous = status;
      }
      notifyListeners();
      if (status.contains('已尝试点击发送') ||
          status.contains('已返回 QQ Bot') ||
          status.contains('超时') ||
          status.contains('未开启')) {
        return;
      }
    }
  }

  Future<void> sendReply(MessageContext context, String message) async {
    if (configStore.config.isMobileMode) {
      throw StateError('手机本机模式请使用 QQ 通知快捷回复发送，OneBot 外部主动发送仅支持最近通知目标');
    }

    final api = _oneBotApi;
    if (api == null) throw StateError('OneBot API 未初始化');

    if (context.groupId != null) {
      await api.sendGroupMessage(int.parse(context.groupId!), message);
      return;
    }

    if (context.senderId != null) {
      await api.sendPrivateMessage(int.parse(context.senderId!), message);
      return;
    }

    throw StateError('无法确定回复目标');
  }

  Future<void> _verifyAiReady() async {
    final chunks = <String>[];
    await for (final chunk in aiOrchestrator.generateResponse([
      ChatMessage(role: 'user', content: '请只回复 OK，用于启动前连通性测试。'),
    ])) {
      chunks.add(chunk);
      if (chunks.join().length > 20) break;
    }
    final text = chunks.join().trim();
    if (text.isEmpty || text.startsWith('[错误') || text.contains('AI 未初始化')) {
      throw StateError('AI 回复测试失败: $text');
    }
  }

  Future<void> _verifyOneBotLogin(BotConfig config) async {
    final api = _oneBotApi!;
    await api.getStatus();
    final login = await api.getLoginInfo();
    final data = login.data;
    final userId = data is Map ? data['user_id']?.toString() : null;
    if (userId == null || userId.isEmpty) {
      throw StateError('OneBot 已连通，但未返回登录 QQ。请先在 NapCat/Lagrange 中完成 QQ 登录。');
    }
    if (config.botQQ.trim().isEmpty) {
      config.botQQ = userId;
      await configStore.save();
    } else if (config.botQQ.trim() != userId) {
      throw StateError(
          '配置的机器人 QQ(${config.botQQ}) 与 OneBot 当前登录 QQ($userId) 不一致');
    }
  }

  Future<void> _startEmbeddedOneBot(BotConfig config) async {
    _embeddedOneBot.onReply = (id, message) async {
      final sent = await _backgroundChannel.invokeMethod<bool>(
        'replyQQNotification',
        {'id': id, 'message': message},
      );
      return sent == true;
    };
    await _embeddedOneBot.start(
      httpPort: 5700,
      wsPort: config.listenPort,
      selfId: int.tryParse(config.botQQ.trim()) ?? 0,
    );
  }

  void _validateConfig(BotConfig config) {
    if (config.isOneBotMode) {
      if (config.botQQ.trim().isEmpty) throw StateError('请填写机器人 QQ 号');
      if (config.goCqhttpUrl.trim().isEmpty) {
        throw StateError('请填写 OneBot HTTP 地址');
      }
    }
    final wsUri = config.hasExplicitWebSocketUrl
        ? Uri.tryParse(config.webSocketUrl)
        : null;
    if (config.isOneBotMode &&
        config.hasExplicitWebSocketUrl &&
        (wsUri == null || (wsUri.scheme != 'ws' && wsUri.scheme != 'wss'))) {
      throw StateError('请填写有效的 OneBot WebSocket 地址，必须以 ws:// 或 wss:// 开头');
    }
    if (config.listenPort <= 0 || config.listenPort > 65535) {
      throw StateError('反向 WebSocket 端口无效');
    }
    if (!config.respondToGroup && !config.respondToPrivate) {
      throw StateError('请至少启用一种响应类型');
    }
  }

  Future<void> _startForegroundService() async {
    try {
      await _backgroundChannel.invokeMethod<bool>('startService');
    } catch (error) {
      _lastError = '前台服务启动失败，但监听已启动: ${_friendlyError(error)}';
    }
  }

  String _friendlyError(Object error) {
    final text = error.toString();
    if (text.contains('Connection refused') || text.contains('errno = 111')) {
      return '连接被拒绝。OneBot 模式下请确认 NapCat/Lagrange 已启动，HTTP/WS 地址和端口正确。';
    }
    if (text.contains('timed out') || text.contains('TimeoutException')) {
      return '连接超时。请确认手机与 OneBot 服务在同一网络，防火墙未拦截端口。';
    }
    if (text.contains('401') || text.contains('403')) {
      return '鉴权失败。请检查 Access Token。';
    }
    return text;
  }

  Future<void> _stopForegroundService() async {
    try {
      await _backgroundChannel.invokeMethod<bool>('stopService');
    } catch (_) {
      // The bot can still stop its in-app listeners even if Android service
      // cleanup is unavailable on this platform.
    }
  }

  @override
  void dispose() {
    unawaited(stop());
    super.dispose();
  }
}
