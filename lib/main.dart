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
  await BackgroundSyncService.runSync(
    bridge: MethodChannelBackgroundSyncBridge(),
  );
}
