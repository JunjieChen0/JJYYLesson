import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/services/chinese_calendar_service.dart';
import 'package:njust_schedule/widgets/calendar_day_cell.dart';

void main() {
  for (final scale in [1.0, 1.6, 2.0]) {
    testWidgets('narrow cell does not overflow at text scale $scale',
        (tester) async {
      // 2026-10-01：国庆节 + 休 角标，再叠加考试角标，最拥挤的情况
      final date = DateTime(2026, 10, 1);
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 36,
                  child: CalendarDayCell(
                    date: date,
                    info: ChineseCalendarService.dayInfo(date),
                    inMonth: true,
                    isToday: false,
                    isSelected: false,
                    hasExam: true,
                    hasClass: true,
                    onTap: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  }
}
