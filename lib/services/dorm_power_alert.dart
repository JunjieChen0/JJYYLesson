import '../l10n/l10n.dart';
import '../models/dorm_power.dart';
import '../repositories/dorm_power_repository.dart';
import '../utils/dorm_power_format.dart';
import 'background_sync_service.dart';
import 'dorm_power_service.dart';
import 'school_site_client.dart';

/// Looks at the electricity after a background sync and warns when it is low.
class DormPowerAlert {
  const DormPowerAlert._();

  static const String launchRoute = 'dorm_power';

  /// The meters are read about once an hour, and nobody runs out that fast.
  static const Duration _interval = Duration(hours: 6);

  static Future<void> check({
    required BackgroundSyncBridge bridge,
    required DormPowerService service,
    required String studentId,
    required Future<T> Function<T>(Future<T> Function() action) signedIn,
    required Future<bool> Function() isSameAccount,
    DormPowerRepository repository = const DormPowerRepository(),
  }) async {
    final low = <DormPower>[];
    Object? failure;
    // Trying again for each room could lock the account.
    var needsLogin = false;
    for (final before in await repository.load(studentId)) {
      if (!before.alertEnabled) continue;
      if (needsLogin && !before.room.isJiangyin) continue;
      final last = before.reading?.checkedAt;
      if (last != null && DateTime.now().difference(last) < _interval) continue;
      final DormPowerReading reading;
      try {
        reading = await signedIn(() => service.read(before.room));
      } catch (e) {
        // The other rooms may still answer.
        failure ??= e;
        // Anything but an answer of the site may come from signing in.
        needsLogin |= !before.room.isJiangyin && e is! SchoolSiteException;
        continue;
      }
      // The user may have signed out or removed the room in the meantime.
      if (!await isSameAccount()) return;
      final next = await repository.update(
        studentId,
        before.room,
        (kept) => kept.withReading(reading),
      );
      if (next == null || !next.isLow || !next.alertEnabled) continue;
      if (!await repository.hasWarned(studentId, next)) low.add(next);
    }
    if (low.isNotEmpty) {
      // A second notice would take the place of the first.
      await bridge.notify(
        category: 'power',
        title: appL10n.dormPowerLowTitle,
        body: [
          for (final power in low)
            appL10n.dormPowerLowBody(
              power.room.label,
              dormPowerAmount(appL10n, power.room, power.reading!.left),
            ),
        ].join('\n'),
        route: launchRoute,
      );
      for (final power in low) {
        await repository.saveWarning(studentId, power);
      }
    }
    if (failure != null) throw failure;
  }
}
