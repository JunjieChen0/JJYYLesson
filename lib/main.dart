import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/app_scope.dart';
import 'services/background_sync_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = await AppController.create();
  runApp(NjustScheduleApp(controller: controller));
}

@pragma('vm:entry-point')
Future<void> backgroundSyncEntrypoint() async {
  WidgetsFlutterBinding.ensureInitialized();
  final bridge = MethodChannelBackgroundSyncBridge();
  var finished = false;
  try {
    await BackgroundSyncService.runSync(bridge: bridge);
    finished = true;
  } catch (e) {
    if (!finished) {
      await bridge.finish(success: false, summary: '后台入口异常：$e');
    }
  }
}
