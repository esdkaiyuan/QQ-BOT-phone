import 'dart:io';

import 'gguf_reader.dart';

class ModelValidator {
  static ModelValidationResult validate(String filePath) {
    final file = File(filePath);
    if (!file.existsSync()) {
      return ModelValidationResult(isValid: false, error: '文件不存在');
    }

    return ModelValidationResult(
      isValid: false,
      error: '本地 GGUF 推理尚未在此 MVP 中启用，请使用云端 API。',
      modelInfo: ModelInfo.unavailable(filePath),
      fileSizeMB: (file.lengthSync() / 1024 / 1024).round(),
    );
  }

  static List<String> findGGUFFiles(String directory) {
    final dir = Directory(directory);
    if (!dir.existsSync()) return [];
    return dir
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.toLowerCase().endsWith('.gguf'))
        .map((file) => file.path)
        .toList();
  }
}

class ModelValidationResult {
  final bool isValid;
  final String? error;
  final ModelInfo? modelInfo;
  final int? fileSizeMB;

  ModelValidationResult({
    required this.isValid,
    this.error,
    this.modelInfo,
    this.fileSizeMB,
  });
}
