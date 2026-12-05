import 'dart:async';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/l10n/l10n.dart';

/// Pins the simulated OS language to Simplified Chinese so the app (which
/// follows the system language by default) renders Chinese in tests.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .localesTestValue = const [Locale('zh', 'CN')];
    // Non-widget code reads the global appL10n; reset it so a test that
    // rendered English cannot leak that language into the next test.
    appL10n = lookupAppLocalizations(const Locale('zh'));
  });
  await testMain();
}
