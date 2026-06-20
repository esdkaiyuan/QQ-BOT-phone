import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/storage/config_store.dart';
import '../../data/storage/chat_history_store.dart';
import '../../core/onebot/onebot_client.dart';
import '../../core/onebot/onebot_service.dart';
import '../../core/message/message_filter.dart';
import '../../core/message/msg_router.dart';
import '../../core/ai/ai_orchestrator.dart';
import '../../core/ai/ai_provider.dart';

// Providers
final botServiceProvider = ChangeNotifierProvider<BotService>((ref) {
  final configStore = ref.read(configStoreProvider);
  final config = configStore.config;
  final aiOrchestrator = ref.read(aiOrchestratorProvider);
  final chatHistory = ref.read(chatHistoryStoreProvider);
  late final BotService service;
  final filter = MessageFilter(
    botQQ: config.botQQ,
    respondToPrivate: config.respondToPrivate,
    respondToGroup: config.respondToGroup,
  );

  service = BotService(
    oneBotClient: OneBotClient(),
    aiOrchestrator: aiOrchestrator,
    configStore: configStore,
    chatHistory: chatHistory,
    readAiConfig: () => ref.read(aiConfigProvider),
    messageRouter: MessageRouter(
      filter: filter,
      aiOrchestrator: aiOrchestrator,
      chatHistory: chatHistory,
      sendReply: (context, message) => service.sendReply(context, message),
    ),
  );

  return service;
});

final connectionStatusProvider = Provider<OneBotConnectionStatus>((ref) {
  return OneBotConnectionStatus.disconnected;
});
