class BotConfig {
  String goCqhttpUrl;
  String oneBotWsUrl;
  String oneBotAccessToken;
  String oneBotPanelUrl;
  String connectionMode;
  String botQQ;
  bool isRunning;
  int listenPort;
  bool respondToPrivate;
  bool respondToGroup;

  BotConfig({
    this.goCqhttpUrl = 'http://127.0.0.1:5700',
    this.oneBotWsUrl = '',
    this.oneBotAccessToken = '',
    this.oneBotPanelUrl = '',
    this.connectionMode = 'mobile',
    this.botQQ = '',
    this.isRunning = false,
    this.listenPort = 8765,
    this.respondToPrivate = true,
    this.respondToGroup = true,
  });

  bool get hasExplicitWebSocketUrl => oneBotWsUrl.trim().isNotEmpty;
  bool get isMobileMode => connectionMode == 'mobile';
  bool get isOneBotMode => connectionMode == 'onebot';

  String get webSocketUrl {
    if (oneBotWsUrl.trim().isNotEmpty) return oneBotWsUrl.trim();
    final uri = Uri.tryParse(goCqhttpUrl);
    final host = uri?.host.isNotEmpty == true ? uri!.host : goCqhttpUrl;
    return 'ws://$host:$listenPort/onebot/v11/ws';
  }

  Map<String, dynamic> toJson() => {
        'goCqhttpUrl': goCqhttpUrl,
        'oneBotWsUrl': oneBotWsUrl,
        'oneBotAccessToken': oneBotAccessToken,
        'oneBotPanelUrl': oneBotPanelUrl,
        'connectionMode': connectionMode,
        'botQQ': botQQ,
        'isRunning': isRunning,
        'listenPort': listenPort,
        'respondToPrivate': respondToPrivate,
        'respondToGroup': respondToGroup,
      };

  factory BotConfig.fromJson(Map<String, dynamic> json) => BotConfig(
        goCqhttpUrl: json['goCqhttpUrl']?.toString() ?? 'http://127.0.0.1:5700',
        oneBotWsUrl: json['oneBotWsUrl']?.toString() ?? '',
        oneBotAccessToken: json['oneBotAccessToken']?.toString() ?? '',
        oneBotPanelUrl: json['oneBotPanelUrl']?.toString() ?? '',
        connectionMode: json['connectionMode']?.toString() ?? 'mobile',
        botQQ: json['botQQ']?.toString() ?? '',
        isRunning: json['isRunning'] == true,
        listenPort: json['listenPort'] is int
            ? json['listenPort'] as int
            : int.tryParse(json['listenPort']?.toString() ?? '') ?? 8765,
        respondToPrivate: json['respondToPrivate'] != false,
        respondToGroup: json['respondToGroup'] != false,
      );
}
