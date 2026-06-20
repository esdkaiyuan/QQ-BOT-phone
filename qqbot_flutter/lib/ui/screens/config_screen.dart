import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import '../../core/onebot/onebot_api.dart';
import '../../core/onebot/onebot_client.dart';
import '../../data/storage/config_store.dart';
import '../../data/models/bot_config.dart';
import '../theme/app_design_tokens.dart';
import '../widgets/ui_components.dart';

class ConfigScreen extends ConsumerStatefulWidget {
  const ConfigScreen({super.key});

  @override
  ConsumerState<ConfigScreen> createState() => _ConfigScreenState();
}

class _ConfigScreenState extends ConsumerState<ConfigScreen> {
  late TextEditingController _urlController;
  late TextEditingController _wsUrlController;
  late TextEditingController _tokenController;
  late TextEditingController _panelUrlController;
  late TextEditingController _botQQController;
  late TextEditingController _portController;
  late TextEditingController _testTargetController;
  late TextEditingController _testMessageController;
  String _connectionMode = 'mobile';
  bool _respondToPrivate = false;
  bool _respondToGroup = true;
  bool _isTestingHttp = false;
  bool _isTestingWs = false;
  bool _isSendingTest = false;
  bool _testTargetIsGroup = true;
  String? _loginInfoText;
  String? _groupCountText;

  @override
  void initState() {
    super.initState();
    final config = ref.read(configStoreProvider).config;
    _urlController = TextEditingController(text: config.goCqhttpUrl);
    _wsUrlController = TextEditingController(text: config.oneBotWsUrl);
    _tokenController = TextEditingController(text: config.oneBotAccessToken);
    _panelUrlController = TextEditingController(text: config.oneBotPanelUrl);
    _botQQController = TextEditingController(text: config.botQQ);
    _portController = TextEditingController(text: config.listenPort.toString());
    _testTargetController = TextEditingController();
    _testMessageController = TextEditingController(text: 'QQ Bot 测试消息');
    _connectionMode = config.connectionMode;
    _respondToPrivate = config.respondToPrivate;
    _respondToGroup = config.respondToGroup;
  }

  @override
  void dispose() {
    _urlController.dispose();
    _wsUrlController.dispose();
    _tokenController.dispose();
    _panelUrlController.dispose();
    _botQQController.dispose();
    _portController.dispose();
    _testTargetController.dispose();
    _testMessageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: '机器人配置',
      showBackButton: false,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Connection section
          SectionHeader(
            title: '连接设置',
            subtitle: _connectionMode == 'mobile'
                ? '手机本机模式不需要 PC 或服务器'
                : '高级模式才需要外部 NapCat/Lagrange 服务',
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.successContainer,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.success.withOpacity(0.18)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 18,
                        color: AppColors.success,
                      ),
                      SizedBox(width: 8),
                      Text(
                        '推荐：手机一键方案',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '不需要填服务器、不需要电脑。手机 QQ 保持登录，打开通知权限，然后回首页启动即可。',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _applyMobilePreset,
                      icon: const Icon(Icons.touch_app_rounded, size: 16),
                      label: const Text('一键配置手机本机'),
                    ),
                  ),
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'mobile',
                  icon: Icon(Icons.phone_android_rounded, size: 16),
                  label: Text('手机一键', style: TextStyle(fontSize: 13)),
                ),
                ButtonSegment(
                  value: 'onebot',
                  icon: Icon(Icons.hub_rounded, size: 16),
                  label: Text('高级外部', style: TextStyle(fontSize: 13)),
                ),
              ],
              selected: {_connectionMode},
              onSelectionChanged: (value) {
                setState(() => _connectionMode = value.first);
              },
            ),
          ),

          if (_connectionMode == 'mobile') ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: const Text(
                  '按顺序做：1. 手机 QQ 登录并开启消息通知；2. 点击下面的权限按钮；3. 去 AI 页选模型或填 Key；4. 回首页点击启动。',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.bgCard,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(color: AppColors.borderLight, width: 0.5),
                ),
                child: Text(
                  '内置 OneBot 会在手机本机运行：HTTP http://127.0.0.1:5700，WebSocket ws://127.0.0.1:${_portController.text.trim().isEmpty ? '8765' : _portController.text.trim()}/onebot/v11/ws',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: OutlinedButton.icon(
                onPressed: _openNotificationSettings,
                icon: const Icon(Icons.notifications_active_rounded, size: 16),
                label: const Text('打开通知监听权限'),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: OutlinedButton.icon(
                onPressed: _openAccessibilitySettings,
                icon: const Icon(Icons.touch_app_rounded, size: 16),
                label: const Text('打开辅助功能发送权限'),
              ),
            ),
          ],

          if (_connectionMode == 'onebot') ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.errorContainer,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: const Text(
                  '高级外部 OneBot 只给已经单独运行 NapCat/Lagrange 的用户使用。你没有电脑服务端时，请点上面的“一键配置手机本机”。',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            _ConfigField(
              label: 'OneBot HTTP 地址',
              hint: 'http://192.168.1.100:5700',
              icon: Icons.cloud_rounded,
              controller: _urlController,
              keyboardType: TextInputType.url,
            ),
            _ConfigField(
              label: 'OneBot WebSocket 地址',
              hint: '正向 WS 可填 ws://192.168.1.100:3001；反向模式留空',
              icon: Icons.settings_ethernet_rounded,
              controller: _wsUrlController,
              keyboardType: TextInputType.url,
            ),
          ],

          if (_connectionMode == 'onebot') ...[
            _ConfigField(
              label: '机器人 QQ 号',
              hint: '请输入 OneBot 当前登录的 QQ 号码',
              icon: Icons.person_outline_rounded,
              controller: _botQQController,
              keyboardType: TextInputType.number,
            ),
            _ConfigField(
              label: 'Access Token',
              hint: 'OneBot 鉴权 Token，可留空',
              icon: Icons.key_rounded,
              controller: _tokenController,
            ),
            _ConfigField(
              label: 'OneBot Web 面板',
              hint: 'http://192.168.1.100:6099，可用于打开登录/二维码页面',
              icon: Icons.open_in_browser_rounded,
              controller: _panelUrlController,
              keyboardType: TextInputType.url,
            ),
            _ConfigField(
              label: '反向 WebSocket 监听端口',
              hint: '8765',
              icon: Icons.cable_rounded,
              controller: _portController,
              keyboardType: TextInputType.number,
            ),
          ],

          // Response settings
          SectionHeader(
            title: '响应设置',
            subtitle: '选择机器人响应的消息类型',
          ),

          _ToggleSetting(
            icon: Icons.chat_bubble_outline_rounded,
            label: '响应群消息',
            description: '检测到 @机器人 时自动回复',
            value: _respondToGroup,
            onChanged: (v) => setState(() => _respondToGroup = v),
          ),

          _ToggleSetting(
            icon: Icons.person_outline_rounded,
            label: '响应私聊消息',
            description: '收到私聊消息时也触发 AI 回复',
            value: _respondToPrivate,
            onChanged: (v) => setState(() => _respondToPrivate = v),
          ),

          const SizedBox(height: 24),

          // Save button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: PrimaryButton(
              label: _connectionMode == 'mobile' ? '保存手机本机配置' : '保存高级配置',
              icon: Icons.check_rounded,
              onPressed: _saveConfig,
            ),
          ),

          const SizedBox(height: 12),

          if (_connectionMode == 'onebot') ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isTestingHttp ? null : _testHttpApi,
                      icon: _isTestingHttp
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.http_rounded, size: 16),
                      label: const Text('测试 HTTP'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isTestingWs ? null : _testWebSocket,
                      icon: _isTestingWs
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(
                              Icons.settings_ethernet_rounded,
                              size: 16,
                            ),
                      label: const Text('测试 WS'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: OutlinedButton.icon(
                onPressed: _isTestingHttp ? null : _testHttpApi,
                icon: const Icon(Icons.verified_user_rounded, size: 16),
                label: const Text('刷新登录状态'),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: OutlinedButton.icon(
                onPressed: _openOneBotPanel,
                icon: const Icon(Icons.login_rounded, size: 16),
                label: const Text('打开 OneBot 登录面板'),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: true,
                    icon: Icon(Icons.groups_rounded, size: 16),
                    label: Text('群聊'),
                  ),
                  ButtonSegment(
                    value: false,
                    icon: Icon(Icons.person_rounded, size: 16),
                    label: Text('私聊'),
                  ),
                ],
                selected: {_testTargetIsGroup},
                onSelectionChanged: (value) {
                  setState(() => _testTargetIsGroup = value.first);
                },
              ),
            ),
            _ConfigField(
              label: _testTargetIsGroup ? '测试群号' : '测试 QQ 号',
              hint: _testTargetIsGroup ? '请输入群号' : '请输入好友 QQ 号',
              icon: _testTargetIsGroup
                  ? Icons.groups_rounded
                  : Icons.person_rounded,
              controller: _testTargetController,
              keyboardType: TextInputType.number,
            ),
            _ConfigField(
              label: '测试消息',
              hint: '发送一条测试消息',
              icon: Icons.message_rounded,
              controller: _testMessageController,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: OutlinedButton.icon(
                onPressed: _isSendingTest ? null : _sendOneBotTestMessage,
                icon: _isSendingTest
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded, size: 16),
                label: const Text('发送测试消息'),
              ),
            ),
          ],

          if (_loginInfoText != null || _groupCountText != null) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.successContainer,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_loginInfoText != null)
                      Text(
                        _loginInfoText!,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.success,
                        ),
                      ),
                    if (_groupCountText != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        _groupCountText!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 80),
        ],
      ),
    );
  }

  BotConfig _draftConfig() {
    return BotConfig(
      goCqhttpUrl: _urlController.text.trim(),
      oneBotWsUrl: _wsUrlController.text.trim(),
      oneBotAccessToken: _tokenController.text.trim(),
      oneBotPanelUrl: _panelUrlController.text.trim(),
      connectionMode: _connectionMode,
      botQQ: _botQQController.text.trim(),
      listenPort: int.tryParse(_portController.text) ?? 8765,
      respondToPrivate: _respondToPrivate,
      respondToGroup: _respondToGroup,
    );
  }

  Future<void> _saveConfig() async {
    final config = _draftConfig();
    await ref.read(configStoreProvider).update(config);
    if (!mounted) return;
    _showSnackBar('配置已保存', isError: false);
  }

  Future<void> _applyMobilePreset() async {
    setState(() {
      _connectionMode = 'mobile';
      _urlController.text = 'http://127.0.0.1:5700';
      _wsUrlController.text = '';
      _tokenController.clear();
      _panelUrlController.clear();
      _portController.text = '8765';
      _respondToPrivate = true;
      _respondToGroup = true;
      _loginInfoText = null;
      _groupCountText = null;
    });
    await ref.read(configStoreProvider).update(_draftConfig());
    if (!mounted) return;
    _showSnackBar('已切换为手机本机方案，接下来授权通知监听', isError: false);
    await _openNotificationSettings();
  }

  Future<void> _testHttpApi() async {
    final config = _draftConfig();
    setState(() => _isTestingHttp = true);
    final api = OneBotApi(
      baseUrl: config.goCqhttpUrl,
      accessToken: config.oneBotAccessToken,
    );
    try {
      final status = await api.getStatus();
      final loginInfo = await api.getLoginInfo();
      OneBotApiResponse? groupList;
      try {
        groupList = await api.getGroupList();
      } catch (_) {
        groupList = null;
      }
      _updateLoginSummary(loginInfo, groupList);
      if (!mounted) return;
      _showSnackBar(
        status.isOk
            ? 'HTTP API 已连通，OneBot 登录信息已读取'
            : 'HTTP API 返回异常: ${status.message ?? status.retcode}',
        isError: !status.isOk,
      );
    } catch (error) {
      if (!mounted) return;
      _showSnackBar('HTTP API 测试失败: ${_friendlyOneBotError(error)}',
          isError: true);
    } finally {
      api.close();
      if (mounted) setState(() => _isTestingHttp = false);
    }
  }

  Future<void> _testWebSocket() async {
    final config = _draftConfig();
    if (config.listenPort <= 0 || config.listenPort > 65535) {
      _showSnackBar('反向 WebSocket 端口无效', isError: true);
      return;
    }

    setState(() => _isTestingWs = true);
    final client = OneBotClient();
    try {
      if (config.hasExplicitWebSocketUrl) {
        final uri = Uri.tryParse(config.webSocketUrl);
        if (uri == null || (uri.scheme != 'ws' && uri.scheme != 'wss')) {
          throw StateError('WebSocket 地址必须以 ws:// 或 wss:// 开头');
        }
        await client.connect(
          config.webSocketUrl,
          accessToken: config.oneBotAccessToken,
        );
        if (!mounted) return;
        _showSnackBar('WebSocket 已连通', isError: false);
      } else {
        await client.listenReverse(port: config.listenPort);
        if (!mounted) return;
        _showSnackBar(
          '反向 WS 端口可监听，请让 OneBot 连接手机 IP:${config.listenPort}',
          isError: false,
        );
      }
    } catch (error) {
      if (!mounted) return;
      _showSnackBar('WebSocket 测试失败: ${_friendlyOneBotError(error)}',
          isError: true);
    } finally {
      await client.dispose();
      if (mounted) setState(() => _isTestingWs = false);
    }
  }

  Future<void> _openOneBotPanel() async {
    final rawUrl = _panelUrlController.text.trim();
    if (rawUrl.isEmpty) {
      _showSnackBar('请先填写 OneBot Web 面板地址', isError: true);
      return;
    }

    final uri = Uri.tryParse(rawUrl);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      _showSnackBar('Web 面板地址必须以 http:// 或 https:// 开头', isError: true);
      return;
    }

    try {
      const channel = MethodChannel('com.qqbot_flutter/background_service');
      await channel.invokeMethod<void>('openUrl', {'url': rawUrl});
    } catch (error) {
      if (!mounted) return;
      _showSnackBar('打开面板失败: $error', isError: true);
    }
  }

  Future<void> _sendOneBotTestMessage() async {
    final config = _draftConfig();
    final target = int.tryParse(_testTargetController.text.trim());
    final message = _testMessageController.text.trim();
    if (target == null || target <= 0) {
      _showSnackBar(_testTargetIsGroup ? '请填写有效群号' : '请填写有效 QQ 号',
          isError: true);
      return;
    }
    if (message.isEmpty) {
      _showSnackBar('测试消息不能为空', isError: true);
      return;
    }

    setState(() => _isSendingTest = true);
    final api = OneBotApi(
      baseUrl: config.goCqhttpUrl,
      accessToken: config.oneBotAccessToken,
    );
    try {
      if (_testTargetIsGroup) {
        await api.sendGroupMessage(target, message);
      } else {
        await api.sendPrivateMessage(target, message);
      }
      if (!mounted) return;
      _showSnackBar('测试消息已发送', isError: false);
    } catch (error) {
      if (!mounted) return;
      _showSnackBar('测试消息发送失败: ${_friendlyOneBotError(error)}', isError: true);
    } finally {
      api.close();
      if (mounted) setState(() => _isSendingTest = false);
    }
  }

  Future<void> _openNotificationSettings() async {
    try {
      const channel = MethodChannel('com.qqbot_flutter/background_service');
      await channel.invokeMethod<void>('openNotificationListenerSettings');
    } catch (error) {
      if (!mounted) return;
      _showSnackBar('打开通知权限设置失败: $error', isError: true);
    }
  }

  Future<void> _openAccessibilitySettings() async {
    try {
      const channel = MethodChannel('com.qqbot_flutter/background_service');
      await channel.invokeMethod<void>('openAccessibilitySettings');
      if (!mounted) return;
      _showSnackBar('请在辅助功能里开启“QQ Bot 辅助发送”', isError: false);
    } catch (error) {
      if (!mounted) return;
      _showSnackBar('打开辅助功能设置失败: $error', isError: true);
    }
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? AppColors.error : AppColors.textPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  String _friendlyOneBotError(Object error) {
    final text = error.toString();
    if (text.contains('Connection refused') || text.contains('errno = 111')) {
      return '连接被拒绝。请确认 NapCat/Lagrange/OneBot 已启动，HTTP 地址不是手机本机 127.0.0.1，端口已开放。';
    }
    if (text.contains('timed out') || text.contains('TimeoutException')) {
      return '连接超时。请确认手机和 OneBot 在同一网络，并检查防火墙/端口。';
    }
    if (text.contains('401') || text.contains('403')) {
      return '鉴权失败。请检查 Access Token 是否和 OneBot 配置一致。';
    }
    return text;
  }

  void _updateLoginSummary(
    OneBotApiResponse loginInfo,
    OneBotApiResponse? groupList,
  ) {
    final data = loginInfo.data;
    final userId = data is Map ? data['user_id']?.toString() : null;
    final nickname = data is Map ? data['nickname']?.toString() : null;
    final groups = groupList?.data is List ? groupList!.data as List : null;
    setState(() {
      _loginInfoText = userId == null
          ? 'OneBot 已连接，但未返回登录 QQ'
          : '已登录 QQ: $userId${nickname == null || nickname.isEmpty ? '' : ' ($nickname)'}';
      _groupCountText = groups == null ? null : '可访问群数量: ${groups.length}';
      if (userId != null && _botQQController.text.trim().isEmpty) {
        _botQQController.text = userId;
      }
    });
  }
}

/// Reusable config field
class _ConfigField extends StatelessWidget {
  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final TextInputType? keyboardType;

  const _ConfigField({
    required this.label,
    required this.hint,
    required this.icon,
    required this.controller,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon, size: 18),
        ),
      ),
    );
  }
}

/// Toggle setting row
class _ToggleSetting extends StatelessWidget {
  final IconData icon;
  final String label;
  final String description;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleSetting({
    required this.icon,
    required this.label,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.borderLight, width: 0.5),
      ),
      child: SwitchListTile(
        secondary: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.primaryContainer,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Icon(icon, size: 16, color: AppColors.primary),
        ),
        title: Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          description,
          style: const TextStyle(fontSize: 12, color: AppColors.textTertiary),
        ),
        value: value,
        onChanged: onChanged,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
    );
  }
}
