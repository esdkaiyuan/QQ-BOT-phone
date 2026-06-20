import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/app.dart';
import 'data/storage/chat_history_store.dart';
import 'data/storage/config_store.dart';
import 'ui/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final configStore = ConfigStore();
  final chatHistoryStore = ChatHistoryStore();
  await configStore.init();
  await chatHistoryStore.init();

  runApp(
    ProviderScope(
      overrides: [
        configStoreProvider.overrideWith((ref) => configStore),
        chatHistoryStoreProvider.overrideWith((ref) => chatHistoryStore),
      ],
      child: const QQBotApp(),
    ),
  );
}

class QQBotApp extends ConsumerWidget {
  const QQBotApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'QQ Bot Framework',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const AppShell(),
    );
  }
}
