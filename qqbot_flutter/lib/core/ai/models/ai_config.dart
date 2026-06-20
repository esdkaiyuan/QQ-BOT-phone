import 'package:flutter/foundation.dart';

class AIProviderConfig extends ChangeNotifier {
  String providerType; // 'cloud' | 'local'
  String apiUrl;
  String apiKey;
  String modelName;
  String systemPrompt;
  double temperature;
  int maxTokens;
  String? localModelPath;

  AIProviderConfig({
    this.providerType = 'cloud',
    this.apiUrl = 'https://api.deepseek.com/v1/chat/completions',
    this.apiKey = '',
    this.modelName = 'deepseek-chat',
    this.systemPrompt = '你是一个QQ群聊机器人助手。请用友好、简洁的方式回复消息。',
    this.temperature = 0.7,
    this.maxTokens = 512,
    this.localModelPath,
  });

  factory AIProviderConfig.fromJson(Map<String, dynamic> json) => AIProviderConfig(
        providerType: json['providerType'] ?? 'cloud',
        apiUrl: json['apiUrl'] ?? 'https://api.deepseek.com/v1/chat/completions',
        apiKey: json['apiKey'] ?? '',
        modelName: json['modelName'] ?? 'deepseek-chat',
        systemPrompt: json['systemPrompt'] ??
            '你是一个QQ群聊机器人助手。请用友好、简洁的方式回复消息。',
        temperature: (json['temperature'] ?? 0.7).toDouble(),
        maxTokens: json['maxTokens'] ?? 512,
        localModelPath: json['localModelPath'],
      );

  Map<String, dynamic> toJson() => {
        'providerType': providerType,
        'apiUrl': apiUrl,
        'apiKey': apiKey,
        'modelName': modelName,
        'systemPrompt': systemPrompt,
        'temperature': temperature,
        'maxTokens': maxTokens,
        'localModelPath': localModelPath,
      };

  bool get isConfigured {
    if (providerType == 'cloud') {
      return apiUrl.isNotEmpty && apiKey.isNotEmpty && modelName.isNotEmpty;
    }
    return localModelPath != null && localModelPath!.isNotEmpty;
  }
}
