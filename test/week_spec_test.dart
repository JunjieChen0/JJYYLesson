import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/models/week_spec.dart';

void main() {
  group('WeekSpec', () {
    test('parses standard range', () {
      final spec = WeekSpec.parse('1-16(周)');
      expect(spec.weeks.length, 16);
      expect(spec.containsWeek(1), isTrue);
      expect(spec.containsWeek(16), isTrue);
      expect(spec.containsWeek(17), isFalse);
      expect(spec.formatCompact(), '1-16周');
    });

    test('parses odd and even week expressions', () {
      final odd = WeekSpec.parse('1-10周(单)');
      expect(odd.weeks, {1, 3, 5, 7, 9});

      final even = WeekSpec.parse('2-10(双周)');
      expect(even.weeks, {2, 4, 6, 8, 10});
    });

    test('parses mixed comma-separated segments and strips section tag', () {
      final spec = WeekSpec.parse('1-3,5,8-10单(周)[02-03节]');
      expect(spec.weeks, {1, 2, 3, 5, 9});
      expect(spec.formatCompact(), '1-3,5,9周');
    });
  });
}
