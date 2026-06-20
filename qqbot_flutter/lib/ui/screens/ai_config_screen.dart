import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/ai/cloud_ai_provider.dart';
import '../../core/ai/ai_provider.dart';
import '../../core/ai/local_ai_provider.dart';
import '../../core/ai/models/ai_config.dart';
import '../../core/ai/models/chat_message.dart';
import '../theme/app_design_tokens.dart';
import '../widgets/ui_components.dart';

class AIConfigScreen extends ConsumerStatefulWidget {
  const AIConfigScreen({super.key});

  static const List<_PresetItem> _presetApis = [
    _PresetItem(
      label: 'DeepSeek',
      url: 'https://api.deepseek.com/v1/chat/completions',
      models: ['deepseek-chat', 'deepseek-reasoner'],
      color: AppColors.primary,
    ),
    _PresetItem(
      label: 'OpenAI',
      url: 'https://api.openai.com/v1/chat/completions',
      models: ['gpt-4o', 'gpt-4o-mini', 'gpt-3.5-turbo'],
      color: AppColors.accentPurple,
    ),
    _PresetItem(
      label: '硅基流动',
      url: 'https://api.siliconflow.cn/v1/chat/completions',
      models: ['Qwen/Qwen2.5-7B-Instruct', 'THUDM/glm-4-flash'],
      color: AppColors.accentTeal,
    ),
    _PresetItem(
      label: 'Moonshot',
      url: 'https://api.moonshot.cn/v1/chat/completions',
      models: ['moonshot-v1-8k', 'moonshot-v1-32k'],
      color: AppColors.accentOrange,
    ),
    _PresetItem(
      label: '小米 MiMo',
      url: 'https://api.xiaomimimo.com/v1/chat/completions',
      models: ['mimo-v2.5-pro', 'mimo-v2-pro'],
      color: AppColors.accentPurple,
    ),
    _PresetItem(
      label: 'StepFun 国内',
      url: 'https://api.stepfun.com/v1/chat/completions',
      models: ['step-3.7-flash', 'step-3.5-flash', 'step-3.5-flash-2603'],
      color: AppColors.primaryDark,
    ),
    _PresetItem(
      label: 'StepFun 国际',
      url: 'https://api.stepfun.ai/v1/chat/completions',
      models: ['step-3.7-flash', 'step-3.5-flash', 'step-3.5-flash-2603'],
      color: AppColors.primaryDark,
    ),
    _PresetItem(
      label: '智谱',
      url: 'https://open.bigmodel.cn/api/paas/v4/chat/completions',
      models: ['glm-5.2', 'glm-4.5', 'glm-4.5-flash'],
      color: AppColors.success,
    ),
  ];

  @override
  ConsumerState<AIConfigScreen> createState() => _AIConfigScreenState();
}

class _AIConfigScreenState extends ConsumerState<AIConfigScreen> {
  List<String> _remoteModels = const [];
  bool _isLoadingModels = false;
  bool _isTestingLocal = false;
  String? _modelLoadError;
  String? _localTestResult;
  String? _remoteModelsApiUrl;

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(aiConfigProvider);
    final isCloud = config.providerType == 'cloud';
    final remoteModels =
        _remoteModelsApiUrl == config.apiUrl ? _remoteModels : const <String>[];
    final selectableModels = _selectableModels(config.apiUrl, remoteModels);

    return PageScaffold(
      title: 'AI 配置',
      showBackButton: false,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Provider type selector
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'cloud',
                  label: Text('云端 API', style: TextStyle(fontSize: 13)),
                  icon: Icon(Icons.cloud_rounded, size: 16),
                ),
                ButtonSegment(
                  value: 'local',
                  label: Text('本地模型', style: TextStyle(fontSize: 13)),
                  icon: Icon(Icons.memory_rounded, size: 16),
                ),
              ],
              selected: {config.providerType},
              onSelectionChanged: (Set<String> selection) {
                ref
                    .read(aiConfigProvider.notifier)
                    .setProviderType(selection.first);
              },
            ),
          ),

          const SizedBox(height: 20),

          if (isCloud) ...[
            // API preset selection
            SectionHeader(
              title: 'API 服务',
              subtitle: '选择预设服务商或使用自定义端点',
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AIConfigScreen._presetApis.map((preset) {
                  final isSelected = config.apiUrl == preset.url;
                  return _ApiPresetChip(
                    label: preset.label,
                    isSelected: isSelected,
                    color: preset.color,
                    onTap: () {
                      ref.read(aiConfigProvider.notifier).setApiUrl(preset.url);
                      _clearRemoteModels();
                      if (preset.models.isNotEmpty &&
                          !preset.models.contains(config.modelName)) {
                        ref
                            .read(aiConfigProvider.notifier)
                            .setModelName(preset.models.first);
                      }
                    },
                  );
                }).toList(),
              ),
            ),

            if (!AIConfigScreen._presetApis.any((p) => p.url == config.apiUrl))
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: TextField(
                  decoration: const InputDecoration(
                    labelText: '自定义 API 端点',
                    hintText: 'https://your-api.com/v1/chat/completions',
                    prefixIcon: Icon(Icons.link_rounded, size: 18),
                  ),
                  onChanged: (value) {
                    ref.read(aiConfigProvider.notifier).setApiUrl(value);
                    _clearRemoteModels();
                  },
                ),
              ),

            const SizedBox(height: 20),

            // API Key
            SectionHeader(title: '认证信息'),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                decoration: InputDecoration(
                  labelText: 'API Key',
                  hintText: 'sk-...',
                  prefixIcon: const Icon(Icons.key_rounded, size: 18),
                  suffixIcon: IconButton(
                    icon: Icon(
                      config.apiKey.isEmpty
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      size: 18,
                    ),
                    onPressed: () {},
                  ),
                ),
                obscureText: config.apiKey.isEmpty,
                onChanged: ref.read(aiConfigProvider.notifier).setApiKey,
              ),
            ),

            const SizedBox(height: 20),

            // Model selection
            SectionHeader(title: '模型选择'),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  _ModelSelector(
                    presets: AIConfigScreen._presetApis,
                    remoteModels: remoteModels,
                    config: config,
                    onChanged: ref.read(aiConfigProvider.notifier).setModelName,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: config.apiUrl.isNotEmpty &&
                                  config.apiKey.isNotEmpty &&
                                  !_isLoadingModels
                              ? () => _fetchRemoteModels(config)
                              : null,
                          icon: _isLoadingModels
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.sync_rounded, size: 16),
                          label: Text(
                            _isLoadingModels
                                ? '正在获取模型'
                                : remoteModels.isEmpty
                                    ? '获取可用模型'
                                    : '重新获取模型',
                          ),
                        ),
                      ),
                      if (remoteModels.isNotEmpty) ...[
                        const SizedBox(width: 10),
                        InfoChip(
                          label: '${remoteModels.length} 个',
                          icon: Icons.check_circle_rounded,
                          textColor: AppColors.success,
                          backgroundColor: AppColors.successContainer,
                        ),
                      ],
                    ],
                  ),
                  if (_modelLoadError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _modelLoadError!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.error,
                      ),
                    ),
                  ],
                  if (!selectableModels.contains(config.modelName)) ...[
                    const SizedBox(height: 12),
                    TextField(
                      decoration: const InputDecoration(
                        labelText: '自定义模型名',
                        hintText: '例如 vendor-model-name',
                        prefixIcon: Icon(Icons.edit_rounded, size: 18),
                      ),
                      controller: TextEditingController(text: config.modelName)
                        ..selection = TextSelection.collapsed(
                          offset: config.modelName.length,
                        ),
                      onChanged:
                          ref.read(aiConfigProvider.notifier).setModelName,
                    ),
                  ],
                ],
              ),
            ),
          ] else ...[
            // Local model section
            SectionHeader(
              title: '本地模型',
              subtitle: '从模型页扫描 PocketPal 已安装的 GGUF 文件',
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.accentPurple.withOpacity(0.06),
                      AppColors.accentPurple.withOpacity(0.02),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(
                    color: AppColors.accentPurple.withOpacity(0.12),
                    width: 0.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.accentPurple.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Icon(Icons.memory_rounded,
                              size: 18, color: AppColors.accentPurple),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            '本地 GGUF 模型',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      '选择 GGUF 后可在本页测试本地推理。若 APK 未打包 llama.cpp 运行库，会显示明确诊断。',
                      style: TextStyle(
                          fontSize: 13, color: AppColors.textSecondary),
                    ),
                    if (config.localModelPath != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.bgSecondary,
                          borderRadius: BorderRadius.circular(AppRadius.xs),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.check_circle_rounded,
                                    size: 14, color: AppColors.success),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    config.modelName,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              config.localModelPath!,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textTertiary,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 12),
                      const Text(
                        '尚未选择模型，请切到“模型”页扫描 PocketPal 模型后选择。',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textTertiary),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: config.localModelPath == null ||
                              config.localModelPath!.isEmpty ||
                              _isTestingLocal
                          ? null
                          : () => _testLocalModel(config),
                      icon: _isTestingLocal
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.chat_rounded, size: 16),
                      label: Text(_isTestingLocal ? '正在测试' : '测试本地对话'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.accentPurple,
                        side: BorderSide(
                          color: AppColors.accentPurple.withOpacity(0.3),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconActionButton(
                    icon: Icons.info_outline_rounded,
                    tooltip: '检测运行时',
                    onPressed: _checkLocalRuntime,
                    color: AppColors.accentPurple,
                  ),
                ],
              ),
            ),

            if (_localTestResult != null) ...[
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.bgSecondary,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Text(
                    _localTestResult!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ],

          const SizedBox(height: 24),

          // Advanced settings
          SectionHeader(
            title: '生成参数',
            subtitle: '调整 AI 回复的行为',
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _SliderSetting(
              label: 'Temperature',
              value: config.temperature,
              min: 0.0,
              max: 2.0,
              divisions: 20,
              icon: Icons.thermostat_rounded,
              description: '值越高回复越有创意',
              onChanged: (v) =>
                  ref.read(aiConfigProvider.notifier).setTemperature(v),
            ),
          ),

          const SizedBox(height: 12),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ConfigField(
              label: '最大回复长度',
              hint: '512',
              icon: Icons.format_size_rounded,
              controller: null,
              keyboardType: TextInputType.number,
              onChanged: (v) {
                final tokens = int.tryParse(v);
                if (tokens != null) {
                  ref.read(aiConfigProvider.notifier).setMaxTokens(tokens);
                }
              },
            ),
          ),

          const SizedBox(height: 20),

          // System prompt
          SectionHeader(title: '角色设定'),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'System Prompt',
                hintText: '设置 AI 的角色和行为...',
                alignLabelWithHint: true,
              ),
              onChanged: ref.read(aiConfigProvider.notifier).setSystemPrompt,
            ),
          ),

          const SizedBox(height: 24),

          // Status indicator
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _ConfigStatusCard(isConfigured: config.isConfigured),
          ),

          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Set<String> _selectableModels(String apiUrl, List<String> remoteModels) {
    final preset =
        AIConfigScreen._presetApis.where((item) => item.url == apiUrl);
    return {
      if (preset.isNotEmpty) ...preset.first.models,
      ...remoteModels,
    };
  }

  void _clearRemoteModels() {
    setState(() {
      _remoteModels = const [];
      _remoteModelsApiUrl = null;
      _modelLoadError = null;
    });
  }

  Future<void> _fetchRemoteModels(AIProviderConfig config) async {
    setState(() {
      _isLoadingModels = true;
      _modelLoadError = null;
    });

    try {
      final models = await CloudAIProvider.fetchAvailableModels(
        apiUrl: config.apiUrl,
        apiKey: config.apiKey,
      );
      if (!mounted) return;
      setState(() {
        _remoteModels = models;
        _remoteModelsApiUrl = config.apiUrl;
      });

      if (!models.contains(config.modelName)) {
        ref.read(aiConfigProvider.notifier).setModelName(models.first);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已获取 ${models.length} 个模型')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _modelLoadError = '获取失败：$error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingModels = false;
        });
      }
    }
  }

  Future<void> _checkLocalRuntime() async {
    final status = await LocalAIProvider.runtimeStatus();
    if (!mounted) return;
    setState(() {
      _localTestResult = status.available
          ? '本地运行时可用：${status.message}'
          : '本地运行时不可用：${status.message}';
    });
  }

  Future<void> _testLocalModel(AIProviderConfig config) async {
    final modelPath = config.localModelPath;
    if (modelPath == null || modelPath.isEmpty) return;

    setState(() {
      _isTestingLocal = true;
      _localTestResult = null;
    });

    final provider = LocalAIProvider(
      modelPath: modelPath,
      temperature: config.temperature,
      maxTokens: config.maxTokens,
    );

    try {
      await provider.initialize();
      final chunks = <String>[];
      await for (final chunk in provider.generate([
        ChatMessage(role: 'user', content: '请用一句中文回复：本地模型测试成功了吗？'),
      ])) {
        chunks.add(chunk);
      }
      if (!mounted) return;
      setState(() {
        _localTestResult = chunks.join().trim().isEmpty
            ? '本地模型已调用，但没有返回内容'
            : chunks.join().trim();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _localTestResult = '本地模型测试失败：$error';
      });
    } finally {
      await provider.dispose();
      if (mounted) {
        setState(() => _isTestingLocal = false);
      }
    }
  }
}

/// API preset chip
class _ApiPresetChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  const _ApiPresetChip({
    required this.label,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.1) : AppColors.bgCard,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(
            color: isSelected ? color : AppColors.borderLight,
            width: isSelected ? 1.2 : 0.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _getIconForLabel(label),
              size: 14,
              color: isSelected ? color : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected ? color : AppColors.textSecondary,
              ),
            ),
            if (isSelected)
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Icon(Icons.check_rounded, size: 14, color: color),
              ),
          ],
        ),
      ),
    );
  }

  IconData _getIconForLabel(String label) {
    switch (label) {
      case 'DeepSeek':
        return Icons.auto_awesome_rounded;
      case 'OpenAI':
        return Icons.rocket_launch_rounded;
      case '硅基流动':
        return Icons.water_rounded;
      case 'Moonshot':
        return Icons.public_rounded;
      case '小米 MiMo':
        return Icons.bolt_rounded;
      case 'StepFun 国内':
      case 'StepFun 国际':
        return Icons.directions_run_rounded;
      case '智谱':
        return Icons.hub_rounded;
      default:
        return Icons.api_rounded;
    }
  }
}

/// Model selector dropdown
class _ModelSelector extends StatelessWidget {
  final List<_PresetItem> presets;
  final List<String> remoteModels;
  final AIProviderConfig config;
  final ValueChanged<String> onChanged;

  const _ModelSelector({
    required this.presets,
    required this.remoteModels,
    required this.config,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final matchingPreset = presets.firstWhere(
      (p) => p.url == config.apiUrl,
      orElse: () => _PresetItem(
          label: '自定义', url: '', models: [], color: AppColors.textTertiary),
    );

    final allModels = {
      ...matchingPreset.models,
      ...remoteModels,
    }.toList();

    return DropdownButtonFormField<String>(
      value: allModels.contains(config.modelName) ? config.modelName : null,
      decoration: const InputDecoration(
        labelText: '模型',
        prefixIcon: Icon(Icons.psychology_rounded, size: 18),
      ),
      items: [
        ...allModels.map((m) => DropdownMenuItem(value: m, child: Text(m))),
        const DropdownMenuItem(value: '__custom__', child: Text('自定义模型...')),
      ],
      onChanged: (v) {
        if (v == '__custom__') {
          onChanged('');
          return;
        }
        if (v != null) onChanged(v);
      },
    );
  }
}

/// Slider setting
class _SliderSetting extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final IconData icon;
  final String description;
  final ValueChanged<double> onChanged;

  const _SliderSetting({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.icon,
    required this.description,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.borderLight, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(AppRadius.xs),
                ),
                child: Icon(icon, size: 14, color: AppColors.primary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      description,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textTertiary),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.bgSecondary,
                  borderRadius: BorderRadius.circular(AppRadius.xs),
                ),
                child: Text(
                  value.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppColors.primary,
              inactiveTrackColor: AppColors.borderLight,
              thumbColor: AppColors.primary,
              overlayColor: AppColors.primary.withOpacity(0.12),
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
            ),
            child: Slider(
              value: value,
              min: min,
              max: max,
              divisions: divisions,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

/// Config status card
class _ConfigStatusCard extends StatelessWidget {
  final bool isConfigured;

  const _ConfigStatusCard({required this.isConfigured});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isConfigured
            ? AppColors.successContainer
            : AppColors.warningContainer,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        children: [
          Icon(
            isConfigured ? Icons.check_circle_rounded : Icons.info_rounded,
            size: 18,
            color: isConfigured ? AppColors.success : AppColors.warning,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isConfigured ? 'AI 配置完整，可以正常使用' : '请完成 API URL、Key 和模型配置',
              style: TextStyle(
                fontSize: 13,
                color:
                    isConfigured ? AppColors.success : AppColors.accentOrange,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Preset item data class
class _PresetItem {
  final String label;
  final String url;
  final List<String> models;
  final Color color;

  const _PresetItem({
    required this.label,
    required this.url,
    required this.models,
    required this.color,
  });
}
