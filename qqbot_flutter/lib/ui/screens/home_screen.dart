import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/bot/bot_service_provider.dart';
import '../../core/onebot/onebot_service.dart';
import '../../data/models/bot_config.dart';
import '../../data/storage/config_store.dart';
import '../theme/app_design_tokens.dart';
import '../widgets/ui_components.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final botService = ref.watch(botServiceProvider);
    final config = ref.watch(configStoreProvider).config;

    return Scaffold(
      backgroundColor: AppColors.bgPrimary,
      body: CustomScrollView(
        slivers: [
          // Hero header with status
          SliverToBoxAdapter(
            child: _buildHeroHeader(context, botService, config),
          ),

          // Stats row
          SliverToBoxAdapter(
            child: _buildStatsRow(context, botService),
          ),

          // Quick actions
          SliverToBoxAdapter(
            child: _buildQuickActions(context, ref, botService),
          ),

          // Connection info
          SliverToBoxAdapter(
            child: _buildConnectionInfo(context, botService, config),
          ),

          // Guide section
          SliverToBoxAdapter(
            child: _buildGuideCard(context),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  /// Hero header with large status indicator and bot avatar
  Widget _buildHeroHeader(
      BuildContext context, BotService botService, BotConfig config) {
    final isRunning = botService.isRunning;
    final hasError = botService.lastError.isNotEmpty;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isRunning
              ? [AppColors.primaryContainer, AppColors.bgCard]
              : hasError
                  ? [AppColors.errorContainer, AppColors.bgCard]
                  : [AppColors.bgSecondary, AppColors.bgCard],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: isRunning
              ? AppColors.primary.withOpacity(0.15)
              : AppColors.borderLight,
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          // Bot avatar
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isRunning
                    ? [AppColors.primary, AppColors.primaryLight]
                    : [AppColors.textTertiary, AppColors.textSecondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppRadius.lg),
              boxShadow: isRunning
                  ? [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.25),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Icon(
              isRunning ? Icons.smart_toy_rounded : Icons.smart_toy_outlined,
              color: AppColors.textOnPrimary,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      config.botQQ.isNotEmpty
                          ? '机器人 ${config.botQQ}'
                          : 'QQ Bot',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(
                      label: isRunning ? '运行中' : '已停止',
                      isActive: isRunning,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  isRunning
                      ? '正在监听 QQ 消息'
                      : hasError
                          ? '连接异常'
                          : '等待启动',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (hasError) ...[
                  const SizedBox(height: 4),
                  Text(
                    botService.lastError,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.error,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Stats row with animated cards
  Widget _buildStatsRow(BuildContext context, BotService botService) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _StatCard(
              icon: Icons.inbox_rounded,
              label: '收到消息',
              value: botService.processedCount.toString(),
              color: AppColors.primary,
              bgColor: AppColors.primaryContainer,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _StatCard(
              icon: Icons.send_rounded,
              label: 'AI 回复',
              value: botService.repliedCount.toString(),
              color: AppColors.success,
              bgColor: AppColors.successContainer,
            ),
          ),
        ],
      ),
    );
  }

  /// Quick action buttons
  Widget _buildQuickActions(
      BuildContext context, WidgetRef ref, BotService botService) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: _ActionButton(
              label: '启动',
              icon: Icons.play_arrow_rounded,
              onPressed: !botService.isRunning
                  ? () => _handleStart(context, ref, botService)
                  : null,
              variant: ButtonVariant.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _ActionButton(
              label: '停止',
              icon: Icons.stop_rounded,
              onPressed: botService.isRunning
                  ? () => _handleStop(context, ref, botService)
                  : null,
              variant: ButtonVariant.secondary,
            ),
          ),
        ],
      ),
    );
  }

  /// Connection info section
  Widget _buildConnectionInfo(
      BuildContext context, BotService botService, BotConfig config) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Card(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Row(
                children: [
                  const Icon(Icons.link_rounded,
                      size: 16, color: AppColors.textSecondary),
                  const SizedBox(width: 6),
                  const Text(
                    '连接信息',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            SettingRow(
              icon: config.isMobileMode
                  ? Icons.phone_android_rounded
                  : Icons.cloud_rounded,
              label: '运行模式',
              value: config.isMobileMode ? '手机本机' : 'OneBot',
            ),
            if (config.isMobileMode)
              const SettingRow(
                icon: Icons.notifications_active_rounded,
                label: '接收方式',
                value: 'QQ 通知 + 快捷回复',
              ),
            if (config.isMobileMode)
              SettingRow(
                icon: Icons.fact_check_rounded,
                label: '通知状态',
                value: botService.lastMobileNotificationStatus,
              ),
            if (config.isMobileMode && botService.isEmbeddedOneBotRunning) ...[
              SettingRow(
                icon: Icons.http_rounded,
                label: '内置 OneBot HTTP',
                value: botService.embeddedOneBotHttpUrl,
              ),
              SettingRow(
                icon: Icons.settings_ethernet_rounded,
                label: '内置 OneBot WS',
                value: botService.embeddedOneBotWsUrl,
              ),
            ],
            if (config.isOneBotMode) ...[
              SettingRow(
                icon: Icons.person_outline_rounded,
                label: '机器人 QQ',
                value: config.botQQ.isEmpty ? '未填写' : config.botQQ,
              ),
              SettingRow(
                icon: Icons.cloud_rounded,
                label: 'OneBot HTTP',
                value: config.goCqhttpUrl,
              ),
              SettingRow(
                icon: Icons.cable_rounded,
                label: config.hasExplicitWebSocketUrl
                    ? 'OneBot WebSocket'
                    : '反向 WS 监听',
                value: config.hasExplicitWebSocketUrl
                    ? config.webSocketUrl
                    : '0.0.0.0:${config.listenPort}',
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Setup guide card
  Widget _buildGuideCard(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Card(
        color: AppColors.primaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.lightbulb_outline_rounded,
                      color: AppColors.primary, size: 18),
                  const SizedBox(width: 8),
                  const Text(
                    '快速开始',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _GuideStep(number: '1', text: '手机 QQ 保持登录并开启消息通知'),
              _GuideStep(number: '2', text: '在「配置」页选择手机本机并打开通知监听权限'),
              _GuideStep(number: '3', text: '在「AI」页配置云端或本地模型'),
              _GuideStep(number: '4', text: '点击「启动」，收到 QQ 通知后自动生成并快捷回复'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _GuideStep({required String number, required String text}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(AppRadius.xs),
            ),
            child: Text(
              number,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style:
                  const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleStart(
      BuildContext context, WidgetRef ref, BotService botService) async {
    try {
      await botService.start();
      if (context.mounted) {
        _showSnackBar(context, '机器人已启动', isError: false);
      }
    } catch (e) {
      if (context.mounted) {
        _showSnackBar(context, '启动失败: ${_friendlyStartError(e)}',
            isError: true);
      }
    }
  }

  String _friendlyStartError(Object error) {
    final text = error.toString();
    if (text.contains('请先完成 AI 配置') || text.contains('AI 未初始化')) {
      return '请先到 AI 页选择模型或填写 Key，再回来启动';
    }
    if (text.contains('AI 回复测试失败')) {
      return 'AI 测试没有返回内容。请到 AI 页点对话测试，确认模型可用';
    }
    if (text.contains('Address already in use') || text.contains('端口')) {
      return '本机 OneBot 端口被占用。请停止后重试，或在配置页改端口';
    }
    if (text.contains('通知') || text.contains('Notification')) {
      return '请到配置页点击“打开通知监听权限”，允许本应用读取 QQ 通知';
    }
    return text.replaceFirst('Bad state: ', '').replaceFirst('Exception: ', '');
  }

  Future<void> _handleStop(
      BuildContext context, WidgetRef ref, BotService botService) async {
    await botService.stop();
    if (context.mounted) {
      _showSnackBar(context, '已停止', isError: false);
    }
  }

  void _showSnackBar(BuildContext context, String message,
      {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? AppColors.error : AppColors.textPrimary,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }
}

/// Stat card component
class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final Color bgColor;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.borderLight, width: 0.5),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  height: 1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textTertiary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Action button component
enum ButtonVariant { primary, secondary, outline }

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final ButtonVariant variant;

  const _ActionButton({
    required this.label,
    required this.icon,
    this.onPressed,
    this.variant = ButtonVariant.primary,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;

    if (variant == ButtonVariant.primary) {
      return SizedBox(
        height: 44,
        child: ElevatedButton(
          onPressed: enabled ? onPressed : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: enabled ? AppColors.primary : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18),
              const SizedBox(width: 6),
              Text(label),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      height: 44,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: enabled ? AppColors.error : AppColors.textTertiary,
          side: BorderSide(
            color: enabled
                ? AppColors.error.withOpacity(0.3)
                : AppColors.borderLight,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18),
            const SizedBox(width: 6),
            Text(label),
          ],
        ),
      ),
    );
  }
}
