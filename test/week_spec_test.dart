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

    test('parses NJUST xskb_print square-bracket and full-width week formats', () {
      expect(WeekSpec.parse('1[周]').weeks, {1});
      expect(WeekSpec.parse('11-18[周]').weeks, {11, 12, 13, 14, 15, 16, 17, 18});
      expect(WeekSpec.parse('12,14-16[周]').weeks, {12, 14, 15, 16});
      expect(
        WeekSpec.parse('2-5,7-18[周]').weeks,
        {2, 3, 4, 5, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18},
      );
      expect(WeekSpec.parse('1-16[单周]').weeks, {1, 3, 5, 7, 9, 11, 13, 15});
      expect(WeekSpec.parse('2-16[双周]').weeks, {2, 4, 6, 8, 10, 12, 14, 16});
      expect(WeekSpec.parse('1-16（周）').weeks, {for (var i = 1; i <= 16; i++) i});
    });
  });
}
