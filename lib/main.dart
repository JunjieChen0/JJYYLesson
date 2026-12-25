import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/app_scope.dart';
import 'l10n/l10n.dart';
import 'repositories/settings_repository.dart';
import 'services/background_sync_service.dart';
import 'services/crash_log.dart';
import 'services/diagnostic_log.dart';
import 'views/startup_error_page.dart';

/// The log of the running app, once it has started.
DiagnosticLog? _log;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _recordUncaughtErrors();
  await _start();
}

void _recordUncaughtErrors() {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    if (!details.silent) {
      CrashLog.record(details.exception, details.stack, log: _log);
    }
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    CrashLog.record(error, stack, log: _log);
    // Not handled: the platform still prints it.
    return false;
  };
}

Future<void> _start() async {
  try {
    final controller = await AppController.create();
    await CrashLog.restoreInto(controller.diagnosticLog);
    _log = controller.diagnosticLog;
    runApp(NjustScheduleApp(controller: controller));
  } catch (error, stack) {
    await CrashLog.record(error, stack);
    runApp(StartupErrorApp(error: error, onRetry: _start));
  }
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
