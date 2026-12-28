import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/l10n/l10n.dart';
import 'package:njust_schedule/models/app_settings.dart';
import 'package:njust_schedule/models/student_affairs_models.dart';
import 'package:njust_schedule/repositories/feature_search_repository.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/student_affairs_client.dart';
import 'package:njust_schedule/views/features_page.dart';
import 'package:njust_schedule/views/student_affairs_page.dart';
import 'package:njust_schedule/views/student_leave_page.dart';
import 'package:njust_schedule/widgets/second_transcript_view.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'fake_web_view.dart';
import 'student_affairs_fake_server.dart';

const _field = ValueKey('feature_search_field');
const _defaultOrder = [
  'xg', 'selection', 'lab', 'innovation', //
  'consulting', 'notices', 'tutors', 'agenda', 'widgets', //
  'classroom', 'teacher_course', 'peer_schedule', 'evaluation', //
  'pan', 'lost_found',
];
const _repository = FeatureSearchRepository();
final _android = TargetPlatformVariant.only(TargetPlatform.android);

Finder _card(String id) => find.byKey(ValueKey('feature_card_$id'));

/// The cards row by row, as they are on the screen.
List<String> _order(WidgetTester tester) {
  final cards = find
      .byWidgetPredicate((w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('feature_card_'))
      .evaluate()
      .map((e) => (e.widget.key! as ValueKey<String>).value)
      .toSet();
  Offset place(String key) => tester.getTopLeft(find.byKey(ValueKey(key)));
  return [
    for (final key in cards.toList()
      ..sort((a, b) {
        final (pa, pb) = (place(a), place(b));
        return pa.dy == pb.dy ? pa.dx.compareTo(pb.dx) : pa.dy.compareTo(pb.dy);
      }))
      key.substring('feature_card_'.length),
  ];
}

void main() {
  late FakeStudentAffairs server;
  late List<String> launched;

  setUp(() {
    SharedPreferences.setMockInitialValues({'njust_student_id': 'student-1'});
    server = FakeStudentAffairs();
    WebViewPlatform.instance = FakeWebView();
    launched = [];
    TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger
      ..setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/url_launcher'),
        (call) async {
          launched.add((call.arguments as Map)['url'] as String);
          return true;
        },
      )
      ..setMockMethodCallHandler(
        const MethodChannel('com.junjie.jjyylesson/system_integration'),
        (_) async => null,
      );
  });

  Future<AppController> open(
    WidgetTester tester, {
    bool signedIn = true,
    Size size = const Size(400, 1400),
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);
    final session = NjustSession(client: server.client);
    final controller =
        await AppController.create(loadAssets: false, session: session);
    addTearDown(controller.dispose);
    if (signedIn) {
      session.cookieJar.saveFromResponse(
        Uri.parse('https://ids.njust.edu.cn/authserver/login'),
        {'set-cookie': 'OTHER=x; Path=/authserver'},
      );
    }
    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: const [Locale('zh', 'CN')],
          home: FeaturesPage(
            createXgClient: (session) =>
                StudentAffairsClient(session, client: server.client),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return controller;
  }

  Future<void> search(WidgetTester tester, String query) async {
    await tester.tap(find.byKey(_field));
    await tester.enterText(find.byKey(_field), query);
    await tester.pumpAndSettle();
  }

  /// Holds a card, drags it over another one and drops it there.
  Future<void> drag(WidgetTester tester, String from, String to) async {
    final target = tester.getCenter(_card(to));
    final gesture = await tester.startGesture(tester.getCenter(_card(from)));
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.moveTo(target);
    await tester.pump(const Duration(milliseconds: 300));
    await gesture.up();
    await tester.pumpAndSettle();
  }

  group('card order', () {
    testWidgets('starts with the chosen default', (tester) async {
      await open(tester);
      final order = _order(tester);
      expect(order.take(_defaultOrder.length), _defaultOrder);
      expect(order, hasLength(20));
    });

    testWidgets('dragging moves a card and is remembered', (tester) async {
      final controller = await open(tester);
      await drag(tester, 'pan', 'xg');
      expect(_order(tester).take(4), ['pan', 'xg', 'selection', 'lab']);
      await drag(tester, 'pan', 'lab');
      expect(_order(tester).take(4), ['xg', 'selection', 'lab', 'pan']);

      final saved = AppSettings.fromJson(
        controller.settingsViewModel.settings.toJson(),
      ).toolOrder;
      expect(saved, hasLength(20));
      await tester.pumpWidget(const SizedBox());
      await open(tester);
      expect(_order(tester).take(4), ['xg', 'selection', 'lab', 'pan']);
    });

    testWidgets('an order kept from before new cards takes them in', (
      tester,
    ) async {
      const kept = [
        'pan', 'xg', 'library', 'map', 'selection', 'classroom', //
        'teacher_course', 'peer_schedule', 'evaluation', 'lost_found', //
        'calendar', 'campus_portal',
      ];
      final controller = await open(tester);
      await controller.settingsViewModel.update(
        controller.settingsViewModel.settings.copyWith(
          toolOrder: [
            'feature_card_gone',
            for (final id in kept) 'feature_card_$id',
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(
        _order(tester),
        [
          ...kept.take(2), 'lab', 'innovation', //
          'consulting', 'notices', 'tutors', 'agenda', 'widgets', //
          ...kept.skip(2).take(9), 'jobs', ...kept.skip(11),
        ],
      );
    });

    testWidgets('a tap still opens and a swipe does not move', (tester) async {
      await open(tester);
      await tester.drag(_card('xg'), const Offset(0, 60));
      await tester.pumpAndSettle();
      expect(_order(tester).take(_defaultOrder.length), _defaultOrder);
      await tester.tap(_card('map'));
      await tester.pumpAndSettle();
      expect(find.text('南京校区'), findsOneWidget);
    });

    testWidgets('dragging to the edge scrolls the page', (tester) async {
      await open(tester, size: const Size(400, 700));
      final gesture = await tester.startGesture(tester.getCenter(_card('xg')));
      await tester.pump(const Duration(milliseconds: 600));
      await gesture.moveTo(const Offset(100, 660));
      for (var i = 0; i < 120; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_order(tester).indexOf('xg'), greaterThanOrEqualTo(8));
      expect(tester.takeException(), isNull);
    });
  });

  group('search across levels', () {
    testWidgets('finds student affairs functions without opening them first', (
      tester,
    ) async {
      await open(tester);
      await search(tester, '在读证明');
      expect(find.text('功能 › 南理学工+'), findsOneWidget);
      await tester.tap(find.widgetWithText(ListTile, '在读证明'));
      // The page keeps a progress bar until the web view has loaded.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final page = tester.widget<StudentAffairsPage>(
        find.byType(StudentAffairsPage),
      );
      expect(page.path, '/enrollmentCertificate');
    }, variant: _android);

    testWidgets('leave opens the page of the app', (tester) async {
      await open(tester);
      await search(tester, '请假申请');
      await tester.tap(find.widgetWithText(ListTile, '请假申请'));
      await tester.pumpAndSettle();
      expect(find.byType(StudentLeavePage), findsOneWidget);
      expect(find.text('测试原因'), findsOneWidget);
    }, variant: _android);

    testWidgets('uses the kept list, also without a network', (tester) async {
      await _repository.saveXgFunctions('student-1', const [
        XgFunctionGroup(
          name: '组',
          functions: [XgFunction(name: '存下的功能', url: '/kept')],
        ),
      ]);
      await _repository.saveXgFunctions('student-2', const [
        XgFunctionGroup(
          name: '组',
          functions: [XgFunction(name: '别人的功能', url: '/other')],
        ),
      ]);
      await open(tester);
      await search(tester, '的功能');
      expect(find.text('存下的功能'), findsOneWidget);
      expect(find.text('别人的功能'), findsNothing);
      expect(server.to('service/list'), isEmpty);
    }, variant: _android);

    testWidgets('a failure leaves the rest of the search working', (
      tester,
    ) async {
      server.overrides['service/list'] = () => http.Response('oops', 500);
      await open(tester);
      await search(tester, '空教室');
      expect(find.widgetWithText(ListTile, '空教室查询'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }, variant: _android);

    testWidgets('signed out, the school is not asked', (tester) async {
      await open(tester, signedIn: false);
      await search(tester, '在读证明');
      expect(server.requests, isEmpty);
    }, variant: _android);

    testWidgets('finds the websites of the service directory', (tester) async {
      await open(tester);
      await search(tester, 'mail.njust');
      await tester.tap(find.byType(ListTile));
      await tester.pumpAndSettle();
      expect(launched, ['https://mail.njust.edu.cn']);
    });

    testWidgets('opens a part of the grades page', (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(400, 900);
      addTearDown(tester.view.reset);
      final controller = await AppController.create(
        loadAssets: false,
        enableOnboardingGate: false,
        enableAutoUpdateCheck: false,
      );
      addTearDown(controller.dispose);
      controller.loginViewModel.setAuthenticatedForTest(true);
      await tester.pumpWidget(NjustScheduleApp(controller: controller));
      await tester.pumpAndSettle();
      await tester.tap(find.text('功能'));
      await tester.pumpAndSettle();
      await search(tester, '第二课堂');
      await tester.tap(find.widgetWithText(ListTile, '第二成绩单'));
      await tester.pumpAndSettle();
      expect(find.byType(SecondTranscriptView).hitTestable(), findsOneWidget);
    });
  });

  group('recent searches', () {
    testWidgets('are offered, reusable and can be cleared', (tester) async {
      await open(tester);
      await tester.tap(find.byKey(_field));
      await tester.pumpAndSettle();
      expect(find.text('最近搜索'), findsNothing);

      await search(tester, '看地图');
      expect(await _repository.loadHistory(), isEmpty);
      await search(tester, '校园地图');
      await tester.tap(find.widgetWithText(ListTile, '校园地图'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('清空搜索'));
      await tester.pumpAndSettle();
      expect(find.text('最近搜索'), findsNothing, reason: 'not in use');

      await tester.tap(find.byKey(_field));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ActionChip, '校园地图'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, '校园地图'), findsOneWidget);

      await tester.tap(find.byTooltip('清空搜索'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('feature_search_clear_recent')));
      await tester.pumpAndSettle();
      expect(find.text('最近搜索'), findsNothing);
      expect(await _repository.loadHistory(), isEmpty);
    });

    test('keep the last eight, newest first, without repeats', () async {
      for (var i = 0; i < 10; i++) {
        await _repository.remember('q$i');
      }
      await _repository.remember('Q5');
      final history = await _repository.loadHistory();
      expect(history, ['Q5', 'q9', 'q8', 'q7', 'q6', 'q4', 'q3', 'q2']);
    });

    testWidgets('signing out with clearing removes everything', (tester) async {
      final controller = await open(tester);
      await _repository.remember('校园地图');
      await _repository.saveXgFunctions('student-1', const [
        XgFunctionGroup(
          name: '组',
          functions: [XgFunction(name: '请假', url: '/leave')],
        ),
      ]);
      await controller.loginViewModel.logout(clearCachedData: true);
      expect(await _repository.loadHistory(), isEmpty);
      expect(await _repository.loadXgFunctions('student-1'), isNull);
    });
  });
}
