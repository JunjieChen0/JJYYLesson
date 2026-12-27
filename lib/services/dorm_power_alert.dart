import '../l10n/l10n.dart';
import '../repositories/dorm_power_repository.dart';
import '../utils/dorm_power_format.dart';
import 'background_sync_service.dart';
import 'dorm_power_service.dart';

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
    final before = await repository.load(studentId);
    if (before == null || !before.alertEnabled) return;
    final last = before.reading?.checkedAt;
    if (last != null && DateTime.now().difference(last) < _interval) return;

    final reading = await signedIn(() => service.read(before.room));
    // The user may have signed out or chosen another room in the meantime.
    if (!await isSameAccount()) return;
    final current = await repository.load(studentId);
    if (current == null || !current.room.isSameAs(before.room)) return;
    final next = current.withReading(reading);
    await repository.save(studentId, next);
    if (!next.isLow || !next.alertEnabled) return;
    // Once for a room and a limit, until it is topped up.
    final warning = '${next.room.path.join('/')} < ${next.threshold}';
    if (await repository.loadWarning(studentId) == warning) return;
    await bridge.notify(
      category: 'power',
      title: appL10n.dormPowerLowTitle,
      body: appL10n.dormPowerLowBody(
        next.room.label,
        dormPowerAmount(appL10n, next.room, reading.left),
      ),
      route: launchRoute,
    );
    await repository.saveWarning(studentId, warning);
  }
}
