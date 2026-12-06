import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/app_scope.dart';
import 'l10n/l10n.dart';
import 'repositories/settings_repository.dart';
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
    // No MaterialApp runs here, so pick the notification language ourselves.
    final settings = await SettingsRepository().loadSettings();
    appL10n = lookupAppLocalizations(
      settings.language.locale ??
          resolveSystemLocale(PlatformDispatcher.instance.locale),
    );
    await BackgroundSyncService.runSync(bridge: bridge);
    finished = true;
  } catch (e) {
    if (!finished) {
      await bridge.finish(success: false, summary: appL10n.bgEntryError('$e'));
    }
  }
}
