import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../ui/screens/home_screen.dart';
import '../ui/screens/config_screen.dart';
import '../ui/screens/ai_config_screen.dart';
import '../ui/screens/model_manager_screen.dart';
import '../ui/screens/chat_log_screen.dart';

class RouterNotifier extends ChangeNotifier {
  int _selectedIndex = 0;

  int get selectedIndex => _selectedIndex;

  void setIndex(int index) {
    _selectedIndex = index;
    notifyListeners();
  }
}

final routerProvider = ChangeNotifierProvider<RouterNotifier>((ref) {
  return RouterNotifier();
});

final pagesProvider = Provider<List<Widget>>((ref) {
  return [
    const HomeScreen(),
    const ConfigScreen(),
    const AIConfigScreen(),
    const ModelManagerScreen(),
    const ChatLogScreen(),
  ];
});

class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final pages = ref.watch(pagesProvider);

    return Scaffold(
      body: IndexedStack(
        index: router.selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: router.selectedIndex,
        onDestinationSelected: ref.read(routerProvider).setIndex,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: '首页',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: '配置',
          ),
          NavigationDestination(
            icon: Icon(Icons.psychology_outlined),
            selectedIcon: Icon(Icons.psychology_rounded),
            label: 'AI',
          ),
          NavigationDestination(
            icon: Icon(Icons.memory_outlined),
            selectedIcon: Icon(Icons.memory_rounded),
            label: '模型',
          ),
          NavigationDestination(
            icon: Icon(Icons.forum_outlined),
            selectedIcon: Icon(Icons.forum_rounded),
            label: '日志',
          ),
        ],
      ),
    );
  }
}
