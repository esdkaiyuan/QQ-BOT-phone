import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/local_model_info.dart';

final localModelScannerProvider = Provider<LocalModelScanner>((ref) {
  return const LocalModelScanner();
});

final localModelsProvider = FutureProvider<List<LocalModelInfo>>((ref) {
  return ref.watch(localModelScannerProvider).scan();
});

class LocalModelScanner {
  static const MethodChannel _channel =
      MethodChannel('com.qqbot_flutter/local_models');

  const LocalModelScanner();

  Future<List<LocalModelInfo>> scan() async {
    if (Platform.isAndroid) {
      final result = await _channel.invokeMethod<List<dynamic>>(
        'scanPocketPalModels',
      );
      return (result ?? const [])
          .whereType<Map>()
          .map((item) => LocalModelInfo.fromMap(item))
          .toList();
    }

    return const [];
  }

  Future<bool> hasAllFilesAccess() async {
    if (!Platform.isAndroid) return false;
    return await _channel.invokeMethod<bool>('hasAllFilesAccess') ?? false;
  }

  Future<void> openAllFilesAccessSettings() async {
    if (!Platform.isAndroid) return;
    await _channel.invokeMethod<void>('openAllFilesAccessSettings');
  }

  Future<LocalModelInfo?> pickGgufModel() async {
    if (Platform.isAndroid) {
      final result = await _channel.invokeMethod<Map<dynamic, dynamic>?>(
        'pickGgufModel',
      );
      if (result == null) return null;
      return LocalModelInfo.fromMap(result);
    }

    return null;
  }
}
