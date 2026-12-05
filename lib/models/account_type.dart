import '../l10n/l10n.dart';

/// Supported NJUST academic account modes.
enum AccountType {
  undergraduate('undergraduate'),
  graduate('graduate');

  const AccountType(this.id);

  final String id;

  String get label => switch (this) {
        AccountType.undergraduate => appL10n.accountUndergraduate,
        AccountType.graduate => appL10n.accountGraduate,
      };

  static AccountType fromId(String? id) {
    for (final value in values) {
      if (value.id == id) return value;
    }
    return AccountType.undergraduate;
  }
}
