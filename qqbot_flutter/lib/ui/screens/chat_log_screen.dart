import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/ai/models/chat_message.dart';
import '../../data/storage/chat_history_store.dart';
import '../theme/app_design_tokens.dart';
import '../widgets/ui_components.dart';

final chatHistoryProvider =
    StateNotifierProvider<ChatHistoryNotifier, List<ChatMessage>>((ref) {
  return ChatHistoryNotifier(ref.watch(chatHistoryStoreProvider));
});

class ChatHistoryNotifier extends StateNotifier<List<ChatMessage>> {
  final ChatHistoryStore _store;
  bool _isGenerating = false;

  ChatHistoryNotifier(this._store) : super([]) {
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    // Load from persistent store
    final messages = _store.messages;
    if (messages.isNotEmpty) {
      state = messages;
    }
  }

  bool get isGenerating => _isGenerating;

  void addMessage(ChatMessage message) {
    state = [...state, message];
    if (state.length > 100) {
      state = state.sublist(state.length - 100);
    }
  }

  void clear() {
    state = [];
    _store.clear();
  }
}

class ChatLogScreen extends ConsumerWidget {
  const ChatLogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messages = ref.watch(chatHistoryProvider);

    return PageScaffold(
      title: '消息日志',
      showBackButton: false,
      scrollable: false,
      actions: [
        if (messages.isNotEmpty)
          TextButton.icon(
            onPressed: () {
              ref.read(chatHistoryProvider.notifier).clear();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('日志已清空'),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: AppColors.textPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(8)),
                  ),
                  margin: EdgeInsets.all(16),
                ),
              );
            },
            icon: const Icon(Icons.delete_outline_rounded, size: 16),
            label: const Text('清空'),
          ),
      ],
      body: messages.isEmpty
          ? _buildEmptyState(context)
          : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final msg = messages[index];
                final isUser = msg.role == 'user';
                final isSystem = msg.role == 'system';

                return _ChatBubble(
                  message: msg,
                  isUser: isUser,
                  isSystem: isSystem,
                  showAvatar: _shouldShowAvatar(messages, index),
                );
              },
            ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.bgSecondary,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: const Icon(
              Icons.chat_bubble_outline_rounded,
              size: 32,
              color: AppColors.textTertiary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '暂无消息日志',
            style: TextStyle(
              fontSize: 15,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '启动机器人后，消息将显示在这里',
            style: TextStyle(fontSize: 13, color: AppColors.textTertiary),
          ),
        ],
      ),
    );
  }

  bool _shouldShowAvatar(List<ChatMessage> messages, int index) {
    if (index == 0) return true;
    final prev = messages[index - 1];
    final curr = messages[index];
    return prev.role != curr.role;
  }
}

String _formatTime(DateTime dt) {
  final now = DateTime.now();
  final diff = now.difference(dt);

  if (diff.inMinutes < 1) return '刚刚';
  if (diff.inMinutes < 60) return '${diff.inMinutes} 分钟前';
  if (diff.inHours < 24) return '${diff.inHours} 小时前';
  if (diff.inDays < 7) return '${diff.inDays} 天前';
  return '${dt.month}/${dt.day} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
}

/// Chat bubble message component
class _ChatBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isUser;
  final bool isSystem;
  final bool showAvatar;

  const _ChatBubble({
    required this.message,
    required this.isUser,
    required this.isSystem,
    required this.showAvatar,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        top: showAvatar ? 12 : 2,
        bottom: 2,
        left: isUser ? 48 : 8,
        right: isUser ? 8 : 48,
      ),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) _buildAvatar(),
          if (!isUser) const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isUser && showAvatar)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 4),
                    child: Text(
                      'AI 助手',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isSystem
                        ? AppColors.warningContainer
                        : isUser
                            ? AppColors.primary
                            : AppColors.bgCard,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isUser ? 16 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 16),
                    ),
                    border: isUser || isSystem
                        ? null
                        : Border.all(color: AppColors.borderLight, width: 0.5),
                    boxShadow: isUser
                        ? null
                        : [
                            BoxShadow(
                              color: AppColors.bgSecondary,
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            ),
                          ],
                  ),
                  child: Text(
                    message.content,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: isUser
                          ? AppColors.textOnPrimary
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Padding(
                  padding: EdgeInsets.only(
                      left: isUser ? 0 : 4, right: isUser ? 4 : 0),
                  child: Text(
                    _formatTime(message.timestamp),
                    style: const TextStyle(
                        fontSize: 10, color: AppColors.textTertiary),
                  ),
                ),
              ],
            ),
          ),
          if (isUser) const SizedBox(width: 8),
          if (isUser) _buildAvatar(),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isUser
              ? [AppColors.accentPurple, AppColors.primary]
              : isSystem
                  ? [AppColors.warning, AppColors.accentOrange]
                  : [AppColors.accentTeal, AppColors.primaryLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Icon(
        isUser
            ? Icons.person_rounded
            : isSystem
                ? Icons.info_rounded
                : Icons.smart_toy_rounded,
        size: 14,
        color: AppColors.textOnPrimary,
      ),
    );
  }
}
