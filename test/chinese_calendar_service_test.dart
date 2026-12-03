import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/services/chinese_calendar_service.dart';

void main() {
  group('ChineseCalendarService.dayInfo', () {
    test('Spring Festival 2026 is lunar new year and a holiday', () {
      final info = ChineseCalendarService.dayInfo(DateTime(2026, 2, 17));

      expect(info.lunarMonth, '正');
      expect(info.lunarDay, '初一');
      expect(info.festivals, contains('春节'));
      expect(info.dayStatus, HolidayDayStatus.rest);
      expect(info.cellLabel, '春节');
      expect(info.hasSpecialCellLabel, isTrue);
    });

    test('adjusted workday is marked as work', () {
      final info = ChineseCalendarService.dayInfo(DateTime(2026, 2, 14));

      expect(info.dayStatus, HolidayDayStatus.work);
      expect(info.holidayName, '春节');
    });

    test('National Day is a rest day', () {
      final info = ChineseCalendarService.dayInfo(DateTime(2026, 10, 1));

      expect(info.dayStatus, HolidayDayStatus.rest);
      expect(info.cellLabel, '国庆节');
    });

    test('solar term takes priority over lunar day text', () {
      final info = ChineseCalendarService.dayInfo(DateTime(2026, 12, 22));

      expect(info.solarTerm, '冬至');
      expect(info.cellLabel, '冬至');
      expect(info.hasSpecialCellLabel, isTrue);
    });

    test('ordinary day shows lunar day, first day shows month name', () {
      final plain = ChineseCalendarService.dayInfo(DateTime(2026, 12, 3));
      expect(plain.dayStatus, HolidayDayStatus.none);
      expect(plain.solarTerm, isEmpty);
      expect(plain.cellLabel, plain.lunarDay);

      final firstDay = ChineseCalendarService.dayInfo(DateTime(2026, 3, 19));
      expect(firstDay.lunarDay, '初一');
      expect(firstDay.cellLabel, '${firstDay.lunarMonth}月');
    });

    test('full description contains ganzhi year and zodiac', () {
      final info = ChineseCalendarService.dayInfo(DateTime(2026, 12, 3));

      expect(info.yearGanZhi, '丙午');
      expect(info.zodiac, '马');
      expect(info.fullLunarText, startsWith('丙午年【马】'));
    });

    test('long solar festival names are not used as cell label', () {
      // 2026-03-30 为三月最后一个周一：全国中小学生安全教育日
      final info = ChineseCalendarService.dayInfo(DateTime(2026, 3, 30));
      expect(info.festivals, contains('全国中小学生安全教育日'));
      expect(info.cellLabel, info.lunarDay);
      expect(info.hasSpecialCellLabel, isFalse);

      final consumer = ChineseCalendarService.dayInfo(DateTime(2026, 3, 15));
      expect(consumer.festivals, contains('消费者权益日'));
      expect(consumer.cellLabel.length, lessThanOrEqualTo(4));
      expect(consumer.hasSpecialCellLabel, isFalse);
    });
  });
}
