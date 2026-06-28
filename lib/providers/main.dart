// import 'package:flutter/material.dart';
// import 'package:flutter_foreground_task/flutter_foreground_task.dart';
// import '../main_navigation.dart';
// import 'package:flutter_foreground_task/flutter_foreground_task.dart';

// @pragma('vm:entry-point')
// void startCallback() {
//   FlutterForegroundTask.setTaskHandler(KhouchouTaskHandler());
// }

// class KhouchouTaskHandler extends TaskHandler {
//   @override
//   Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}

//   @override
//   void onRepeatEvent(DateTime timestamp) {
//     FlutterForegroundTask.sendDataToMain({'action': 'check'});
//   }

//   @override
//   Future<void> onDestroy(DateTime timestamp) async {}
// }

// void _initForegroundTask() {
//   FlutterForegroundTask.init(
//     androidNotificationOptions: AndroidNotificationOptions(
//       channelId: 'khouchou_channel',
//       channelName: 'Khouchou – Service actif',
//       channelDescription: 'Surveillance des horaires de prière en arrière-plan',
//       channelImportance: NotificationChannelImportance.LOW,
//       priority: NotificationPriority.LOW,
//       iconData: const NotificationIconData(
//         resType: ResourceType.mipmap,
//         resPrefix: ResourcePrefix.ic,
//         name: 'launcher',
//       ),
//     ),
//     iosNotificationOptions: const IOSNotificationOptions(
//       showNotification: true,
//       playSound: false,
//     ),
//     foregroundTaskOptions: ForegroundTaskOptions(
//       eventAction: ForegroundTaskEventAction.repeat(15000),
//       autoRunOnBoot: true,
//       autoRunOnMyPackageReplaced: true,
//       allowWakeLock: true,
//       allowWifiLock: true,
//     ),
//   );
// }

// void main() {
//   WidgetsFlutterBinding.ensureInitialized();
//   _initForegroundTask();
//   runApp(const KhouchouApp());
// }

// class KhouchouApp extends StatelessWidget {
//   const KhouchouApp({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       title: 'الخشوع',
//       debugShowCheckedModeBanner: false,
//       theme: ThemeData(
//         colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF095D40)),
//         useMaterial3: true,
//       ),
//       home: const WithForegroundTask(child: MainNavigation()),
//     );
//   }
// }
