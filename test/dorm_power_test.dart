import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/dorm_power.dart';
import 'package:njust_schedule/repositories/dorm_power_repository.dart';
import 'package:njust_schedule/services/background_sync_service.dart';
import 'package:njust_schedule/services/diagnostic_log.dart';
import 'package:njust_schedule/services/dorm_power_alert.dart';
import 'package:njust_schedule/services/dorm_power_service.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/school_site_client.dart';
import 'package:njust_schedule/views/dorm_power_page.dart';
import 'package:njust_schedule/widgets/dorm_power_row.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _student = '1001';
const _repository = DormPowerRepository();
const _room = DormRoom.nanjing(
  label: '1舍 第1层 101',
  path: ['0&学校', '010&1舍', '001&第1层', '0101&101'],
);

http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json'},
    );

/// The campus card and the system of Jiangyin.
class _School {
  double left = 42.5;
  bool signedIn = true;
  bool isOffline = false;

  /// How many calls refuse the token before it is taken.
  int refusals = 0;
  int signIns = 0;
  final forms = <Map<String, String>>[];
  Object jiangyinHome = const {
    'isTogether': false,
    'roomList': [
      {'meterType': 2, 'balance': 3.0},
      {'meterType': 1, 'balance': 18.25, 'togetherBalance': 0},
    ],
  };

  late final client = MockClient((request) async {
    final path = request.url.path;
    if (isOffline) throw http.ClientException('offline');
    if (request.url.host == 'ecard.njust.edu.cn') {
      expect(request.url.scheme, 'http', reason: 'it does not speak https');
    }
    if (path.endsWith('/authserver/login') && signedIn) {
      return http.Response('', 302, headers: {
        'location': '${request.url.queryParameters['service']}&ticket=ST-1'
            .replaceFirst('http:', 'https:'),
      });
    }
    if (path.endsWith('/cas/login/wisedu')) {
      signIns++;
      return http.Response('', 302, headers: {
        'location':
            'http://ecard.njust.edu.cn/plat-pc?synjones-auth=secret$signIns',
      });
    }
    if (path.endsWith('/getThirdData')) return _card(request);
    if (path.endsWith('/Main/Login')) {
      return (jsonDecode(request.body) as Map)['userName'] == 'A101'
          ? _json({'token': 't', 'username': 'A101'})
          : http.Response.bytes(utf8.encode('宿舍号不存在'), 400);
    }
    if (path.endsWith('/GetHomeData')) {
      expect(request.headers['Authorization'], 'Bearer t');
      return _json(jiangyinHome);
    }
    return http.Response('<html></html>', 200);
  });

  http.Response _card(http.Request request) {
    expect(request.headers['synjones-auth'], 'bearer secret$signIns');
    if (refusals > 0) {
      refusals--;
      return _json({'code': 401}, 401);
    }
    final form = request.bodyFields;
    forms.add(form);
    if (form['type'] == 'IEC') {
      return _json({
        'code': 200,
        'map': {
          'showData': {'信息': '当前房间剩余电量为$left度,抄表时间2026-12-27 22:00:03'},
        },
      });
    }
    const lists = [
      ['0&学校'],
      ['010&1舍', '020&2舍'],
      ['001&第1层', '002&第2层'],
      ['0101&101', '0102&102'],
    ];
    return _json({
      'code': 200,
      'map': {
        'data': [
          for (final value in lists[int.parse(form['level']!)])
            {'name': value.split('&').last, 'value': value},
        ],
      },
    });
  }

  DormPowerService get service => DormPowerService(NjustSession(client: client));
}

class _Bridge implements BackgroundSyncBridge {
  final notices = <({String body, String route})>[];

  @override
  Future<void> notify({
    required String category,
    required String title,
    required String body,
    required String route,
  }) async =>
      notices.add((body: body, route: route));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

DormPower _power({double left = 50, Duration age = const Duration(days: 1)}) =>
    DormPower(
      room: _room,
      reading: DormPowerReading(
        left: left,
        checkedAt: DateTime.now().subtract(age),
      ),
    );

void main() {
  late _School school;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    school = _School();
  });

  group('service', () {
    test('sends what was chosen, and reads what is left', () async {
      final service = school.service;
      final buildings = await service.options(['0&学校']);
      expect(buildings.map((o) => o.name), ['1舍', '2舍']);
      expect(school.forms.single, {
        'feeitemid': '181',
        'type': 'select',
        'level': '1',
        'campus': '0&学校',
      });

      final reading = await service.read(_room);
      expect(reading.left, 42.5);
      expect(reading.meterTime, '2026-12-27 22:00');
      expect(school.forms.last['room'], '0101&101');
      expect(school.signIns, 1);
    });

    test('signs in again once when the token has expired', () async {
      school.refusals = 1;
      expect((await school.service.read(_room)).left, 42.5);
      expect(school.signIns, 2);

      school.refusals = 2;
      await expectLater(
        school.service.read(_room),
        throwsA(isA<SchoolSiteException>()),
      );
    });

    test('asks to sign in when IDS does', () {
      school.signedIn = false;
      expect(school.service.read(_room), throwsA(isA<IdsLoginException>()));
    });

    test('Jiangyin: takes the electricity meter, or says why not', () async {
      final service = school.service;
      expect((await service.read(DormRoom.jiangyin('A101'))).left, 18.25);
      await expectLater(
        service.read(DormRoom.jiangyin('nobody')),
        throwsA(
          isA<SchoolSiteException>()
              .having((e) => e.message, 'message', '宿舍号不存在'),
        ),
      );
      school.jiangyinHome = {'roomList': <Object>[]};
      await expectLater(
        service.read(DormRoom.jiangyin('A101')),
        throwsA(isA<SchoolSiteException>()),
      );
    });

    test('the token never reaches the diagnostic log', () async {
      final session = NjustSession(client: school.client);
      await DormPowerService(session).read(_room);
      expect(session.log.exportText(), isNot(contains('secret1')));
      expect(
        DiagnosticLog.sanitize('x?synjones-auth=abc&b=1'),
        isNot(contains('abc')),
      );
    });
  });

  group('alert', () {
    late _Bridge bridge;
    setUp(() => bridge = _Bridge());

    Future<void> check({bool sameAccount = true}) => DormPowerAlert.check(
          bridge: bridge,
          service: school.service,
          studentId: _student,
          signedIn: <T>(action) => action(),
          isSameAccount: () async => sameAccount,
        );

    /// As if the last look was a day ago.
    Future<void> age() async {
      await _repository.save(_student, [
        for (final kept in await _repository.load(_student))
          DormPower.fromJson({
            ...kept.toJson(),
            'reading': {
              ...kept.reading!.toJson(),
              'checkedAt': '2026-01-01T00:00:00',
            },
          })!,
      ]);
    }

    test('warns once, and again after a top-up', () async {
      await _repository.save(_student, [_power()]);
      school.left = 8;
      await check();
      expect(bridge.notices.single.route, 'dorm_power');
      expect(bridge.notices.single.body, contains('8 度'));

      await age();
      await check();
      expect(bridge.notices, hasLength(1));

      await age();
      school.left = 90;
      await check();
      await age();
      school.left = 9;
      await check();
      expect(bridge.notices, hasLength(2));
    });

    test('stays quiet when it should', () async {
      await check();
      expect(school.signIns, 0);

      school.left = 8;
      await _repository.save(_student, [_power(age: const Duration(hours: 1))]);
      await check();
      await _repository.save(_student, [_power().withAlert(isEnabled: false)]);
      await check();
      expect(school.signIns, 0);

      await _repository.save(_student, [_power()]);
      await check(sameAccount: false);
      expect(bridge.notices, isEmpty);
      expect((await _repository.load(_student)).single.reading!.left, 50);
    });

    test('tells of all rooms that are low in one notice', () async {
      await _repository.save(_student, [
        _power(),
        DormPower(room: DormRoom.jiangyin('nobody')),
        DormPower(room: DormRoom.jiangyin('A101')),
      ]);
      school.left = 8;
      await expectLater(check(), throwsA(isA<SchoolSiteException>()));
      expect(bridge.notices.single.body, contains('8 度'));
      expect(bridge.notices.single.body, contains('18.25 元'));
      await _repository.save(_student, [
        for (final kept in await _repository.load(_student))
          kept.reading == null
              ? kept
              : kept.withReading(
                  DormPowerReading(
                    left: kept.reading!.left,
                    checkedAt: DateTime(2026),
                  ),
                ),
      ]);
      await expectLater(check(), throwsA(isA<SchoolSiteException>()));
      expect(bridge.notices, hasLength(1));
    });
  });

  group('page', () {
    Future<AppController> open(WidgetTester tester, Widget child) async {
      SharedPreferences.setMockInitialValues({
        'njust_last_student_id': _student,
      });
      final controller = await AppController.create(
        loadAssets: false,
        session: NjustSession(client: school.client),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: MaterialApp(home: child),
        ),
      );
      await tester.pumpAndSettle();
      return controller;
    }

    testWidgets('a room is chosen step by step and then kept', (tester) async {
      final controller = await open(tester, const DormPowerPage());
      for (final name in ['1舍', '第1层', '101']) {
        await tester.tap(find.byType(DropdownButtonFormField<DormOption>).last);
        await tester.pumpAndSettle();
        await tester.tap(find.text(name).last);
        await tester.pumpAndSettle();
      }
      expect(find.text('1舍 第1层 101'), findsOneWidget);
      expect(find.text('42.50 度'), findsOneWidget);
      expect(find.byType(DropdownButtonFormField<DormOption>), findsNothing);

      final id = controller.loginViewModel.lastStudentId;
      expect((await _repository.load(id)).single.room.path, _room.path);
      await tester.tap(find.text('50 度'));
      await tester.pumpAndSettle();
      expect((await _repository.load(id)).single.threshold, 50);
      expect(find.text('电量不足，记得及时充值'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a list that failed to load can be asked for again', (
      tester,
    ) async {
      school.isOffline = true;
      await open(tester, const DormPowerPage());
      expect(find.byType(DropdownButtonFormField<DormOption>), findsNothing);
      school.isOffline = false;
      await tester.tap(find.byKey(const ValueKey('dorm_power_retry')));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<DormOption>));
      await tester.pumpAndSettle();

      // What could not be loaded is not shown as chosen.
      school.isOffline = true;
      await tester.tap(find.text('1舍').last);
      await tester.pumpAndSettle();
      expect(find.text('1舍'), findsNothing);
      expect(find.byType(DropdownButtonFormField<DormOption>), findsOneWidget);
    });

    testWidgets('a wrong dormitory number is not kept', (tester) async {
      final controller = await open(tester, const DormPowerPage());
      await tester.tap(find.text('江阴校区'));
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('dorm_power_account'));
      final query = find.byKey(const ValueKey('dorm_power_query'));
      await tester.tap(find.byKey(const ValueKey('dorm_power_whole')));
      await tester.pumpAndSettle();
      await tester.enterText(field, 'wrong');
      await tester.pump();
      await tester.tap(query);
      await tester.pumpAndSettle();
      expect(find.text('宿舍号不存在'), findsOneWidget);
      final id = controller.loginViewModel.lastStudentId;
      expect(await _repository.load(id), isEmpty);

      await tester.enterText(field, 'A101');
      await tester.pump();
      await tester.tap(query);
      await tester.pumpAndSettle();
      expect(find.text('18.25 元'), findsOneWidget);
    });

    testWidgets('a building and a room make the number', (tester) async {
      await open(tester, const DormPowerPage());
      await tester.tap(find.text('江阴校区'));
      await tester.pumpAndSettle();
      final building = find.byKey(const ValueKey('dorm_power_building'));
      final room = find.byKey(const ValueKey('dorm_power_room'));
      final query = find.byKey(const ValueKey('dorm_power_query'));
      await tester.enterText(building, '1');
      await tester.pump();
      expect(tester.widget<FilledButton>(query).onPressed, isNull);
      await tester.enterText(room, '103');
      await tester.pump();
      expect(find.text('查询 01103'), findsOneWidget);

      await tester.tap(find.text('青年公寓'));
      await tester.pump();
      await tester.enterText(building, '诚意楼');
      await tester.enterText(room, 'a102');
      await tester.pump();
      expect(find.text('查询 诚意楼A102'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('keeps three rooms, and removes one after asking', (
      tester,
    ) async {
      final controller = await open(tester, const DormPowerPage());
      final id = controller.loginViewModel.lastStudentId;
      Future<void> pick(String room) async {
        for (final name in ['1舍', '第1层', room]) {
          await tester.tap(
            find.byType(DropdownButtonFormField<DormOption>).last,
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(name).last);
          await tester.pumpAndSettle();
        }
      }

      final add = find.byKey(const ValueKey('dorm_power_add'));
      Future<void> tapAdd() async {
        await tester.scrollUntilVisible(
          add,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(add);
        await tester.pumpAndSettle();
      }

      await tester.binding.setSurfaceSize(const Size(400, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await pick('101');
      await tapAdd();
      await pick('102');
      await tapAdd();
      // The same room again is not kept twice.
      await pick('101');
      expect(await _repository.load(id), hasLength(2));
      await tapAdd();
      await tester.tap(find.text('江阴校区'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('dorm_power_whole')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('dorm_power_account')),
        'A101',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('dorm_power_query')));
      await tester.pumpAndSettle();
      expect(await _repository.load(id), hasLength(3));
      expect(find.text('最多保留 3 个宿舍'), findsOneWidget);

      await tester.tap(find.byTooltip('移除').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('lost_found_confirm')));
      await tester.pumpAndSettle();
      expect(
        [for (final power in await _repository.load(id)) power.room.label],
        ['1舍 第1层 102', 'A101'],
      );
      expect(find.text('添加宿舍'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('saving does not forget which rooms were warned about', () async {
      final low = _power(left: 8);
      await _repository.save(_student, [low]);
      await _repository.saveWarning(_student, low);
      await _repository.update(
        _student,
        _room,
        (kept) => kept.withReading(_power(left: 7).reading!),
      );
      expect(await _repository.hasWarned(_student, low), isTrue);
      await _repository.save(_student, [_power()]);
      expect(await _repository.hasWarned(_student, low), isFalse);
    });

    testWidgets('signed out, rooms in Jiangyin are still read', (tester) async {
      school.signedIn = false;
      final controller = await open(tester, const SizedBox());
      final id = controller.loginViewModel.lastStudentId;
      await _repository.save(id, [
        _power(),
        DormPower(room: DormRoom.jiangyin('A101')),
      ]);
      await tester.pumpWidget(
        AppScope(
          controller: controller,
          child: const MaterialApp(home: DormPowerPage()),
        ),
      );
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.textContaining('18.25'), findsWidgets);
    });

    test('the one room of earlier versions is kept', () async {
      SharedPreferences.setMockInitialValues({
        'njust_dorm_power_v1_$_student': jsonEncode(_power().toJson()),
      });
      final kept = (await _repository.load(_student)).single;
      expect(kept.room.isSameAs(_room), isTrue);
      expect(kept.reading!.left, 50);
    });

    test('numbers in Jiangyin follow the rules of the school', () {
      String? of(JiangyinDormKind kind, String building, String room) =>
          kind.accountOf(building: building, room: room);
      expect(of(JiangyinDormKind.student, '10', '103'), '10103');
      expect(of(JiangyinDormKind.student, '10', '1103'), isNull);
      expect(of(JiangyinDormKind.student, '', '103'), isNull);
      expect(of(JiangyinDormKind.teacher, '1', '103'), '教师公寓01103');
      expect(of(JiangyinDormKind.teacher, '12', '1103'), '教师公寓121103');
      expect(of(JiangyinDormKind.youth, '诚意楼', 'A10'), isNull);
    });

    testWidgets('the line in the balance card asks again when old', (
      tester,
    ) async {
      const row = Scaffold(
        body: DormPowerRow(studentId: _student, isDemo: false),
      );
      await open(tester, row);
      expect(find.text('选择宿舍'), findsOneWidget);
      expect(school.signIns, 0);

      await _repository.save(_student, [
        _power(),
        DormPower(room: DormRoom.jiangyin('A101')),
      ]);
      await tester.pumpWidget(const SizedBox());
      final controller = await AppController.create(
        loadAssets: false,
        session: NjustSession(client: school.client),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        AppScope(controller: controller, child: const MaterialApp(home: row)),
      );
      await tester.pumpAndSettle();
      expect(find.text('42.50 度'), findsOneWidget);
      expect(find.text('18.25 元'), findsOneWidget);
      expect((await _repository.load(_student)).first.reading!.left, 42.5);
    });
  });
}
