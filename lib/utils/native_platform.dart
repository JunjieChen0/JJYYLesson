import 'package:flutter/foundation.dart' show visibleForTesting;

import 'native_platform_stub.dart'
    if (dart.library.io) 'native_platform_io.dart' as impl;

@visibleForTesting
bool? debugOverrideIsAndroidHost;

bool get isRunningOnAndroidHost =>
    debugOverrideIsAndroidHost ?? impl.isRunningOnAndroidHost;
