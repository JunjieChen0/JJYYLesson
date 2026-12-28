import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/dorm_power.dart';

/// Keeps the rooms and their last readings on this device, for each account.
class DormPowerRepository {
  const DormPowerRepository();

  static const int maxRooms = 3;

  static String _key(String studentId) => 'njust_dorm_power_v1_$studentId';

  static String _warningKey(String studentId) =>
      'njust_dorm_power_warning_v1_$studentId';

  Future<List<DormPower>> load(String studentId) async =>
      _read(await SharedPreferences.getInstance(), studentId);

  static List<DormPower> _read(SharedPreferences prefs, String studentId) {
    try {
      final json = jsonDecode(prefs.getString(_key(studentId)) ?? '[]');
      return [
        // Up to 2.4.9 there was one room, without a list around it.
        for (final item in json is List ? json : [json])
          if (item is Map<String, dynamic>) ?DormPower.fromJson(item),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> save(String studentId, List<DormPower> rooms) async {
    final prefs = await SharedPreferences.getInstance();
    await _write(prefs, studentId, rooms);
  }

  static Future<void> _write(
    SharedPreferences prefs,
    String studentId,
    List<DormPower> rooms,
  ) async {
    await prefs.setString(
      _key(studentId),
      jsonEncode([for (final power in rooms) power.toJson()]),
    );
    // Once there is power again, the next warning is a new one.
    final low = {
      for (final power in rooms)
        if (power.isLow && power.alertEnabled) power.warning,
    };
    final warnings = _readWarnings(prefs, studentId);
    final kept = warnings.where(low.contains).toList();
    if (kept.length < warnings.length) {
      await _writeWarnings(prefs, studentId, kept);
    }
  }

  /// Applies [change] to the rooms as they are kept now, and returns the
  /// result.
  Future<List<DormPower>> edit(
    String studentId,
    List<DormPower> Function(List<DormPower> kept) change,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    // Background sync writes from outside the running app.
    await prefs.reload();
    // Read and written without a pause, so no other change is lost.
    final rooms = change(_read(prefs, studentId));
    await _write(prefs, studentId, rooms);
    return rooms;
  }

  /// Changes what is kept of one room with [change]. Returns what is kept
  /// then, or null if the room is not among it any more.
  Future<DormPower?> update(
    String studentId,
    DormRoom room,
    DormPower Function(DormPower kept) change,
  ) async {
    final rooms = await edit(
      studentId,
      (kept) => [
        for (final power in kept)
          power.room.isSameAs(room) ? change(power) : power,
      ],
    );
    return rooms.where((power) => power.room.isSameAs(room)).firstOrNull;
  }

  /// Whether the user was already told what [power] would warn about.
  ///
  /// Kept apart because only background sync uses it: the app would write back
  /// what it had read before.
  Future<bool> hasWarned(String studentId, DormPower power) async =>
      _readWarnings(await SharedPreferences.getInstance(), studentId)
          .contains(power.warning);

  Future<void> saveWarning(String studentId, DormPower power) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    await _writeWarnings(
      prefs,
      studentId,
      {..._readWarnings(prefs, studentId), power.warning},
    );
  }

  static List<String> _readWarnings(SharedPreferences prefs, String studentId) =>
      const LineSplitter().convert(prefs.getString(_warningKey(studentId)) ?? '');

  static Future<void> _writeWarnings(
    SharedPreferences prefs,
    String studentId,
    Iterable<String> warnings,
  ) =>
      warnings.isEmpty
          ? prefs.remove(_warningKey(studentId))
          : prefs.setString(_warningKey(studentId), warnings.join('\n'));

  Future<void> clear(String studentId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(studentId));
    await prefs.remove(_warningKey(studentId));
  }
}
