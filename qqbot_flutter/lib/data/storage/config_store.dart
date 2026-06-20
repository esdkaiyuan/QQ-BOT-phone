import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../models/bot_config.dart';

class ConfigStore extends ChangeNotifier {
  static const String _fileName = 'qqbot_config.json';

  BotConfig _config = BotConfig();
  bool _isInitialized = false;

  BotConfig get config => _config;
  bool get isInitialized => _isInitialized;

  Future<void> init() async {
    try {
      final file = await _configFile();
      if (await file.exists()) {
        final text = await file.readAsString();
        if (text.trim().isNotEmpty) {
          _config = BotConfig.fromJson(jsonDecode(text));
          _config.isRunning = false;
        }
      }
    } catch (_) {
      _config = BotConfig();
    }
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> update(BotConfig config) async {
    _config = config;
    await save();
  }

  Future<void> save() async {
    final file = await _configFile();
    await file.parent.create(recursive: true);
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(_config.toJson()),
    );
    notifyListeners();
  }

  Future<File> _configFile() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}${Platform.pathSeparator}$_fileName');
  }
}

final configStoreProvider = ChangeNotifierProvider<ConfigStore>((ref) {
  return ConfigStore();
});
