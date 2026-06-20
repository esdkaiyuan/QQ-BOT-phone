class BotBackgroundService {
  final _events = const Stream<String>.empty();

  Stream<String> get eventStream => _events;

  bool get isRunning => false;

  Future<bool> start() async => false;
  Future<bool> stop() async => true;
  Future<void> showNotification(String title, String body) async {}
  Future<bool> isBackgroundExecutionAllowed() async => false;
  Future<bool> requestIOSBackgroundMode() async => true;
  void dispose() {}
}
