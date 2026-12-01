/// Supported NJUST academic account modes.
enum AccountType {
  undergraduate('undergraduate', '本科生教务 (bkjw)'),
  graduate('graduate', '研究生系统'),
  demo('demo', '离线演示模式');

  const AccountType(this.id, this.label);

  final String id;
  final String label;

  static AccountType fromId(String? id) {
    for (final value in values) {
      if (value.id == id) return value;
    }
    return AccountType.undergraduate;
  }
}
