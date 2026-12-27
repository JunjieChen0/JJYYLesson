import '../l10n/l10n.dart';
import '../models/dorm_power.dart';

/// [amount] with the unit the campus counts in.
String dormPowerAmount(AppLocalizations l10n, DormRoom room, double amount) {
  final number = amount == amount.roundToDouble()
      ? amount.toStringAsFixed(0)
      : amount.toStringAsFixed(2);
  return room.isJiangyin
      ? l10n.dormPowerYuan(number)
      : l10n.dormPowerKwh(number);
}
