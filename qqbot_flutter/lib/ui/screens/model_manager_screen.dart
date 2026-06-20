import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/ai/ai_provider.dart';
import '../../data/models/local_model_info.dart';
import '../../data/models/preset_model.dart';
import '../../data/storage/local_model_scanner.dart';
import '../theme/app_design_tokens.dart';
import '../widgets/ui_components.dart';

final presetModelsProvider = Provider<List<PresetModel>>((ref) {
  return [
    const PresetModel(
      id: 'qwen2.5-1.5b',
      name: 'Qwen2.5-1.5B-Instruct',
      description: '阿里通义千问，中文对话首选',
      downloadUrl: 'https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF',
      sizeMB: 1024,
      quantization: 'Q4_K_M',
      parameterCount: 1500000000,
      recommended: true,
    ),
    const PresetModel(
      id: 'llama3.2-1b',
      name: 'Llama-3.2-1B-Instruct',
      description: 'Meta 轻量模型，多语言平衡',
      downloadUrl:
          'https://huggingface.co/meta-llama/Llama-3.2-1B-Instruct-GGUF',
      sizeMB: 700,
      quantization: 'Q4_K_M',
      parameterCount: 1000000000,
      recommended: true,
    ),
    const PresetModel(
      id: 'gemma2-2b',
      name: 'Gemma-2-2B-it',
      description: 'Google 开源，多语言优秀',
      downloadUrl: 'https://huggingface.co/google/gemma-2-2b-it-GGUF',
      sizeMB: 1500,
      quantization: 'Q4_K_M',
      parameterCount: 2000000000,
      recommended: false,
    ),
    const PresetModel(
      id: 'phi3.5-mini',
      name: 'Phi-3.5-mini-instruct',
      description: '微软小模型，英文质量高',
      downloadUrl:
          'https://huggingface.co/microsoft/Phi-3.5-mini-instruct-GGUF',
      sizeMB: 2000,
      quantization: 'Q4_K_M',
      parameterCount: 3800000000,
      recommended: false,
    ),
  ];
});

class ModelManagerScreen extends ConsumerWidget {
  const ModelManagerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final models = ref.watch(presetModelsProvider);
    final localModels = ref.watch(localModelsProvider);

    return PageScaffold(
      title: '模型管理',
      showBackButton: false,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header description
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Text(
              '下载 GGUF 格式模型，用于本地 AI 推理',
              style:
                  const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ),

          SectionHeader(
            title: '本机可用',
            subtitle: '自动扫描或手动选择 GGUF 模型',
            trailing: IconActionButton(
              icon: Icons.refresh_rounded,
              tooltip: '重新扫描',
              onPressed: () => ref.invalidate(localModelsProvider),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: OutlinedButton.icon(
              onPressed: () => _pickLocalModel(context, ref),
              icon: const Icon(Icons.folder_open_rounded, size: 16),
              label: const Text('手动选择 GGUF 文件'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: BorderSide(color: AppColors.primary.withOpacity(0.25)),
              ),
            ),
          ),

          localModels.when(
            data: (items) => _LocalModelsSection(models: items),
            loading: () => const _LocalModelsLoading(),
            error: (error, _) => _LocalModelsError(
              message: error.toString(),
              onRetry: () => ref.invalidate(localModelsProvider),
              onOpenSettings: () => ref
                  .read(localModelScannerProvider)
                  .openAllFilesAccessSettings(),
            ),
          ),

          SectionHeader(
            title: '推荐下载',
            subtitle: '没有扫描到模型时，可按需下载 GGUF 文件',
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          ),

          // Model list
          ...models.map((model) => _ModelCard(model: model)),

          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Future<void> _pickLocalModel(BuildContext context, WidgetRef ref) async {
    try {
      final model = await ref.read(localModelScannerProvider).pickGgufModel();
      if (model == null) return;
      ref
          .read(aiConfigProvider.notifier)
          .selectLocalModel(model.path, name: model.name);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已选择 ${model.name}')),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('选择模型失败: $error')),
      );
    }
  }
}

class _LocalModelsSection extends ConsumerWidget {
  final List<LocalModelInfo> models;

  const _LocalModelsSection({required this.models});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (models.isEmpty) {
      return Container(
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.borderLight, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.search_off_rounded,
                    size: 18, color: AppColors.textTertiary),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '暂未扫描到本地 GGUF 模型',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              '如果 PocketPal 私有目录无法扫描，请使用系统文件选择器手动选择 .gguf 文件。',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickLocalModel(context, ref),
                    icon: const Icon(Icons.folder_open_rounded, size: 16),
                    label: const Text('手动选择'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: BorderSide(
                          color: AppColors.primary.withOpacity(0.25)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconActionButton(
                  icon: Icons.refresh_rounded,
                  tooltip: '重新扫描',
                  onPressed: () => ref.invalidate(localModelsProvider),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Column(
      children: models.map((model) => _LocalModelCard(model: model)).toList(),
    );
  }

  Future<void> _pickLocalModel(BuildContext context, WidgetRef ref) async {
    try {
      final model = await ref.read(localModelScannerProvider).pickGgufModel();
      if (model == null) return;
      ref
          .read(aiConfigProvider.notifier)
          .selectLocalModel(model.path, name: model.name);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已选择 ${model.name}')),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('选择模型失败: $error')),
      );
    }
  }
}

class _LocalModelCard extends ConsumerWidget {
  final LocalModelInfo model;

  const _LocalModelCard({required this.model});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(aiConfigProvider);
    final isSelected = config.localModelPath == model.path;
    final quantization = model.quantization;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: isSelected
              ? AppColors.success.withOpacity(0.35)
              : AppColors.borderLight,
          width: isSelected ? 1 : 0.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.successContainer,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: const Icon(
                    Icons.memory_rounded,
                    color: AppColors.success,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        model.name,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        model.path,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textTertiary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (isSelected)
                  const Padding(
                    padding: EdgeInsets.only(left: 8),
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.success,
                      size: 20,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                InfoChip(label: model.sizeLabel, icon: Icons.storage_rounded),
                if (quantization.isNotEmpty)
                  InfoChip(label: quantization, icon: Icons.compress_rounded),
                InfoChip(label: model.source, icon: Icons.folder_rounded),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isSelected
                    ? null
                    : () {
                        ref
                            .read(aiConfigProvider.notifier)
                            .selectLocalModel(model.path, name: model.name);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('已选择 ${model.name}')),
                        );
                      },
                icon: Icon(
                  isSelected
                      ? Icons.check_rounded
                      : Icons.playlist_add_check_rounded,
                  size: 16,
                ),
                label: Text(isSelected ? '已选择' : '使用此模型'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocalModelsLoading extends StatelessWidget {
  const _LocalModelsLoading();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.borderLight, width: 0.5),
      ),
      child: const Row(
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 12),
          Text(
            '正在扫描 PocketPal 模型...',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _LocalModelsError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final VoidCallback onOpenSettings;

  const _LocalModelsError({
    required this.message,
    required this.onRetry,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warningContainer,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.info_rounded, size: 18, color: AppColors.warning),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  '扫描本地模型失败',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style:
                const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onOpenSettings,
                  icon: const Icon(Icons.folder_special_rounded, size: 16),
                  label: const Text('授权扫描'),
                ),
              ),
              const SizedBox(width: 10),
              IconActionButton(
                icon: Icons.refresh_rounded,
                tooltip: '重试',
                onPressed: onRetry,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ModelCard extends StatelessWidget {
  final PresetModel model;

  const _ModelCard({required this.model});

  @override
  Widget build(BuildContext context) {
    final isRecommended = model.recommended;
    final sizeGB = (model.sizeMB / 1024).toStringAsFixed(1);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: isRecommended
              ? AppColors.accentPurple.withOpacity(0.2)
              : AppColors.borderLight,
          width: 0.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // Model icon
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isRecommended
                          ? [AppColors.accentPurple, AppColors.primary]
                          : [AppColors.textTertiary, AppColors.textSecondary],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(
                    Icons.memory_rounded,
                    color: AppColors.textOnPrimary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              model.name,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          if (isRecommended)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.accentPurple.withOpacity(0.1),
                                borderRadius:
                                    BorderRadius.circular(AppRadius.full),
                              ),
                              child: const Text(
                                '推荐',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.accentPurple,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        model.description,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Meta info chips
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                InfoChip(
                  label: '$sizeGB GB',
                  icon: Icons.storage_rounded,
                ),
                InfoChip(
                  label: model.quantization,
                  icon: Icons.compress_rounded,
                ),
                InfoChip(
                  label: _formatParams(model.parameterCount),
                  icon: Icons.people_rounded,
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Action row
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showDownloadInfo(context, model),
                    icon: const Icon(Icons.download_rounded, size: 16),
                    label: const Text('下载'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: BorderSide(
                          color: AppColors.primary.withOpacity(0.25)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconActionButton(
                  icon: Icons.open_in_new_rounded,
                  onPressed: () => _showDownloadInfo(context, model),
                  tooltip: '前往下载',
                  color: AppColors.accentTeal,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showDownloadInfo(BuildContext context, PresetModel model) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(model.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('大小: ${(model.sizeMB / 1024).toStringAsFixed(1)} GB'),
            const SizedBox(height: 4),
            Text('量化: ${model.quantization}'),
            const SizedBox(height: 16),
            const Text(
              '请从 HuggingFace 下载 GGUF 文件:',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            SelectableText(
              model.downloadUrl,
              style: const TextStyle(fontSize: 12, color: AppColors.primary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  String _formatParams(int count) {
    if (count >= 1000000000)
      return '${(count / 1000000000).toStringAsFixed(1)}B 参数';
    if (count >= 1000000) return '${(count / 1000000).toStringAsFixed(0)}M 参数';
    return '$count 参数';
  }
}
