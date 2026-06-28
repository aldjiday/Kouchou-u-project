import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

class PrayerTaskHandler extends TaskHandler {
  static const MethodChannel _channel = MethodChannel('com.khouchou/volume');

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}

  @override
  void onRepeatEvent(DateTime timestamp) async {
    try {
      await _channel.invokeMethod(
        'setSilentMode',
        {
          'silent': true,
        },
      );
    } catch (_) {}
  }

  @override
  Future<void> onDestroy(DateTime timestamp) async {}

  @override
  void onNotificationPressed() {
    FlutterForegroundTask.launchApp();
  }
}
