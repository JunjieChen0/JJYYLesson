import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/classroom_availability.dart';
import 'package:njust_schedule/services/njust_jwc_service.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/views/empty_classroom_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _periods = ['010203', '0405', '0607', '080910', '111213', '14'];

String _cell(String inner) => '<td><nobr>$inner</nobr></td>';

String _lesson(String name, String teacher, String groups) =>
    '<div id="" class="kbcontent1">$name<br>$teacher<br> $groups </div>';

/// Laid out as the school does it: seven days of six columns.
String _table(Map<String, Map<(int, int), String>> rooms) {
  const days = ['一', '二', '三', '四', '五', '六', '日'];
  final buffer = StringBuffer('<html><body><table id="kbtable" border="1">'
      '<tr><td></td>${[for (final d in days) '<td colspan="6">星期$d</td>'].join()}</tr>'
      '<tr><td>教室\\节次</td>${[for (final _ in days) ..._periods.map((p) => '<td>$p</td>')].join()}</tr>');
  rooms.forEach((name, lessons) {
    buffer.write('<tr><td>$name</td>');
    for (var day = 1; day <= 7; day++) {
      for (var i = 0; i < _periods.length; i++) {
        buffer.write(_cell(lessons[(day, i)] ?? '&nbsp;'));
      }
    }
    buffer.write('</tr>');
  });
  return '$buffer</table></body></html>';
}

class _Session extends NjustSession {
  final List<Map<String, String>> weekQueries = [];

  @override
  Future<String> getHtml(
    Uri uri, {
    Map<String, String>? headers,
    Duration? timeout,
  }) async =>
      '<select name="xnxqh"><option value="2026-2027-1" selected></option>'
      '</select>';

  @override
  Future<String> postFormHtml(
    Uri uri,
    Map<String, String> fields, {
    Map<String, String>? headers,
  }) async {
    if (uri == NjustJwcService.classroomBuildingsAjaxUri) {
      return jsonEncode([
        {'dm': '1', 'dmmc': 'Ⅰ教学楼'},
        {'dm': '6', 'dmmc': 'Ⅳ教学楼'},
      ]);
    }
    if (uri == NjustJwcService.freeClassroomJsjyUri) return '';
    if (fields['xq2'] == '7') weekQueries.add(fields);
    return _table({
      'IV-B205': {
        (1, 0): _lesson('有机化学', '董伟 (4-6周)', '9251032901'),
        (3, 4): _lesson('最优化理论', '严涛 (6周)', '9231133701') +
            _lesson('最优化理论', '严涛 (6周)', '临班1'),
      },
      'Ⅳ-A411': const {},
    });
  }
}

void main() {
  group('one room out of the table of a building', () {
    test('its lessons land on the right day and period', () {
      final week = NjustJwcService.parseClassroomWeekHtml(
        _table({
          'Ⅳ-A411': {(1, 0): _lesson('别的课', '别人', '1')},
          'Ⅳ-A41': {
            (1, 0): _lesson('有机化学', '董伟 (4-6周)', '9251032901'),
            (7, 3): _lesson('讲座', '', ''),
          },
        }),
        roomName: 'Ⅳ-A41',
      );
      expect(week.keys, [1, 2, 3, 4, 5, 6, 7]);
      expect(week[1]!.slots[0].occupiedText, '有机化学\n董伟 (4-6周)\n9251032901');
      expect(week[7]!.slots[3].occupiedText, '讲座');
      final busy = [
        for (final MapEntry(:key, :value) in week.entries)
          for (final slot in value.slots)
            if (!slot.isFree) (key, slot.slotIndex),
      ];
      expect(busy, [(1, 0), (7, 3)]);
    });

    test('a name in a block of its own, and marks for a free period', () {
      final week = NjustJwcService.parseClassroomWeekHtml(
        _table({
          '<div>四工A203</div>': {(1, 0): '<div>-</div>', (2, 1): '<div>考试</div>'},
        }),
        roomName: '四工A203',
      );
      expect(week[1]!.slots[0].isFree, isTrue);
      expect(week[2]!.slots[1].occupiedText, '考试');
    });

    test('an unknown room or an empty answer gives nothing', () {
      expect(
        NjustJwcService.parseClassroomWeekHtml(
          _table({'Ⅳ-A411': const {}}),
          roomName: 'Ⅳ-A999',
        ),
        isEmpty,
      );
      expect(
        NjustJwcService.parseClassroomWeekHtml('<p></p>', roomName: 'x'),
        isEmpty,
      );
    });
  });

  test('the building is recognised by the name of the room', () {
    BuildingOption b(String name) => BuildingOption(id: name, name: name);
    final nanjing = [b('江阴亲民'), b('Ⅰ教学楼'), b('Ⅱ教学楼'), b('Ⅲ教学楼'), b('Ⅳ教学楼')];
    expect(buildingOfRoom('Ⅳ-A411', nanjing)?.name, 'Ⅳ教学楼');
    expect(buildingOfRoom('IV-B205', nanjing)?.name, 'Ⅳ教学楼');
    expect(buildingOfRoom('I-106', nanjing)?.name, 'Ⅰ教学楼');
    expect(buildingOfRoom('Ⅲ-201', nanjing)?.name, 'Ⅲ教学楼');
    expect(buildingOfRoom('兵博102', nanjing), isNull);
    final jiangyin = [b('江阴'), b('致真楼A'), b('格物楼'), b('致理楼A')];
    expect(buildingOfRoom('江阴格物C301', jiangyin)?.name, '格物楼');
    expect(buildingOfRoom('江阴致理A108', jiangyin)?.name, '致理楼A');
    final wings = [b('格物楼A'), b('格物楼B'), b('实验楼'), b('物理实验楼')];
    expect(buildingOfRoom('格物楼B201', wings)?.name, '格物楼B');
    expect(buildingOfRoom('江阴格物B201', wings)?.name, '格物楼B');
    expect(buildingOfRoom('物理实验楼301', wings)?.name, '物理实验楼');
  });

  Future<_Session> openRooms(
    WidgetTester tester, {
    bool Function(String)? isInitialBuilding,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final session = _Session()
      ..cookieJar.importRawCookieHeader('a=1', domain: 'bkjw.njust.edu.cn');
    final controller =
        await AppController.create(loadAssets: false, session: session);
    addTearDown(controller.dispose);
    await tester.binding.setSurfaceSize(const Size(360, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: MaterialApp(
          home: EmptyClassroomPage(
            initialWeek: 6,
            isInitialBuilding: isInitialBuilding,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return session;
  }

  testWidgets('a room opens its whole week and turns the weeks', (
    tester,
  ) async {
    final session = await openRooms(tester);
    await tester.scrollUntilVisible(
      find.text('IV-B205'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('IV-B205'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('room_whole_week')));
    await tester.pumpAndSettle();

    expect(find.text('第6周'), findsOneWidget);
    expect(session.weekQueries.single['jzwid'], '6');
    expect(session.weekQueries.single['zc1'], '6');
    expect(find.text('有机化学'), findsOneWidget);
    expect(find.text('空闲'), findsNWidgets(33));

    await tester.tap(find.text('最优化理论'));
    await tester.pumpAndSettle();
    expect(find.text('临班1'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('下一周'));
    await tester.pumpAndSettle();
    expect(find.text('第7周'), findsOneWidget);
    await tester.tap(find.byTooltip('上一周'));
    await tester.pumpAndSettle();
    expect(
      [for (final query in session.weekQueries) query['zc1']],
      ['6', '7'],
      reason: 'a week seen before is not asked for again',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the map can choose the building to start with', (tester) async {
    await openRooms(tester, isInitialBuilding: (name) => name == 'Ⅳ教学楼');
    expect(find.text('Ⅳ教学楼'), findsOneWidget);
  });
}
