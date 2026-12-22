import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/schedule_result.dart';
import 'package:njust_schedule/services/safari_import_service.dart';
import 'package:njust_schedule/views/root_page.dart';
import 'package:njust_schedule/views/web_import_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _emptyCells = '<td></td><td></td><td></td><td></td><td></td><td></td>';

String _schedulePage({String paging = '', String course = '测试课程甲'}) => '''
<html><head><title>学期理论课表</title></head><body>
<form id="Form1"><select name="xnxq01id">
<option value="2026-2027-1" selected="selected">2026-2027-1</option></select>
<table id="kbtable">
<tr><th></th><th>星期一</th><th>星期二</th><th>星期三</th><th>星期四</th>
<th>星期五</th><th>星期六</th><th>星期日</th></tr>
<tr><th>第一大节</th><td><div class="kbcontent">$course<br/>
<font title="老师">教师甲</font><br/><font title="周次(节次)">1-16(周)[01-02节]</font><br/>
<font title="教室">教学楼 101</font></div></td>$_emptyCells</tr></table>
<table id="dataList"><tr><th>序号</th><th>课程号</th><th>课程名称</th><th>学分</th></tr>
<tr><td>1</td><td>001</td><td>$course</td><td>2.0</td></tr></table>
$paging</form></body></html>''';

String _bundle(Map<String, String> pages, {int version = 1}) =>
    jsonEncode({
      'jjyyImport': version,
      'capturedAt': '2026-12-22T01:02:03.000Z',
      'pages': pages,
    });

const _empty = ScheduleResult(semester: '', courses: []);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ScheduleResult> read(String text) =>
      SafariImportService.readSchedule(text, previous: _empty);

  group('readSchedule', () {
    test('replays the captured page through the normal JWC parser', () async {
      final result = await read(_bundle({'schedule': _schedulePage()}));

      expect(result.semester, '2026-2027-1');
      expect(result.courses.single.name, '测试课程甲');
      expect(result.courses.single.courseCode, '001');
      expect(result.courses.single.weekday, 1);
      expect(result.syncedAt?.toUtc(), DateTime.utc(2026, 12, 22, 1, 2, 3));
    });

    test('ignores whitespace around the pasted text', () async {
      final result = await read('\n ${_bundle({'schedule': _schedulePage()})} ');
      expect(result.courses, hasLength(1));
    });

    test('rejects a capture that misses one of the detail pages', () async {
      final text = _bundle({'schedule': _schedulePage(paging: '共 2 页')});
      await expectLater(read(text), throwsA(isA<FormatException>()));
    });

    test('accepts all detail pages', () async {
      final page = _schedulePage(paging: '共 2 页');
      final result = await read(_bundle({'schedule': page, 'schedule2': page}));
      expect(result.courses, hasLength(1));
    });

    test('shows the reason reported by the shortcut', () async {
      await expectLater(
        read('JJYY导入失败：请先登录教务系统'),
        throwsA(
          isA<FormatException>()
              .having((e) => e.message, 'message', contains('请先登录教务系统')),
        ),
      );
    });

    for (final (name, text) in [
      ('empty text', ''),
      ('unrelated text', '你好'),
      ('other JSON', '{"a":1}'),
      ('a JSON list', '[1]'),
      ('an unknown version', _bundle({'schedule': _schedulePage()}, version: 9)),
      ('a missing schedule', _bundle({'calendar': '<html></html>'})),
      ('a login page', _bundle({'schedule': '<form id="pwdFromId"></form>'})),
    ]) {
      test('rejects $name', () async {
        await expectLater(read(text), throwsA(isA<FormatException>()));
      });
    }
  });

  group('web app', () {
    String? clipboard;
    String? copied;

    Future<AppController> pump(WidgetTester tester) async {
      // Drop loads that an earlier test left unfinished.
      rootBundle.clear();
      SharedPreferences.setMockInitialValues({});
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return call.method == 'Clipboard.getData' && clipboard != null
              ? {'text': clipboard}
              : null;
        },
      );
      await tester.binding.setSurfaceSize(const Size(390, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final controller = await AppController.create(loadAssets: false);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        NjustScheduleApp(controller: controller, webImport: true),
      );
      await tester.pumpAndSettle();
      return controller;
    }

    testWidgets('opens on the import page and enters after pasting',
        (tester) async {
      clipboard = _bundle({'schedule': _schedulePage()});
      final controller = await pump(tester);
      expect(find.byType(WebImportPage), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('web_import_paste_btn')));
      await tester.pumpAndSettle();

      expect(controller.scheduleViewModel.schedule.courses, hasLength(1));
      expect(find.byType(RootPage), findsOneWidget);
    });

    testWidgets('copies the shortcut script', (tester) async {
      await pump(tester);
      // Reading the bundled script needs real time.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ExpansionTile));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('web_import_copy_btn')));
      await tester.pumpAndSettle();
      expect(copied, contains('completion('));
    });

    testWidgets('keeps the page and explains a bad paste', (tester) async {
      clipboard = '你好';
      final controller = await pump(tester);
      await tester.tap(find.byKey(const ValueKey('web_import_paste_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('web_import_error')), findsOneWidget);
      expect(controller.scheduleViewModel.schedule.courses, isEmpty);
      expect(find.byType(RootPage), findsNothing);
    });
  });
}
