import 'dart:async';

import 'package:flutter/widgets.dart';

import '../data/schedule_time_format.dart';

/// Shared clock for pages that show the current time, today or a countdown.
final LiveClock liveClock = LiveClock();

/// Notifies at the start of every minute and when the app returns to the
/// foreground. It only runs while a page listens and the app is visible.
class LiveClock extends ChangeNotifier {
  Timer? _timer;
  AppLifecycleListener? _lifecycle;

  @override
  void addListener(VoidCallback listener) {
    super.addListener(listener);
    if (_lifecycle != null) return;
    _lifecycle = AppLifecycleListener(onResume: _resume, onHide: _stopTimer);
    _scheduleNextMinute();
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (hasListeners) return;
    _stopTimer();
    _lifecycle?.dispose();
    _lifecycle = null;
  }

  void _resume() {
    _scheduleNextMinute();
    notifyListeners();
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _scheduleNextMinute() {
    _stopTimer();
    _timer = Timer(untilNextMinute(ScheduleTimeFormat.nowBeijing()), () {
      _scheduleNextMinute();
      notifyListeners();
    });
  }

  /// Slightly past the boundary, so a page never still reads the old minute.
  static Duration untilNextMinute(DateTime now) => Duration(
        milliseconds: 60050 - now.second * 1000 - now.millisecond,
      );
}
