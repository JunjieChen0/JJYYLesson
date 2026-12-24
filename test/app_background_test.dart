import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/services/onboarding_service.dart';
import 'package:njust_schedule/views/donate_page.dart';
import 'package:njust_schedule/widgets/local_background_image_io.dart' as io;
import 'package:njust_schedule/widgets/local_background_image_stub.dart' as web;
import 'package:shared_preferences/shared_preferences.dart';

Future<Uint8List> _blackPng() async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawPaint(Paint()..color = Colors.black);
  final image = await recorder.endRecording().toImage(90, 180);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('jjyy_bg_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  Finder pictures() => find.byWidgetPredicate(
        (w) => w is RawImage && w.colorBlendMode == BlendMode.modulate,
      );

  for (final liquidGlass in [true, false]) {
    testWidgets('picture is behind every page, glass=$liquidGlass', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        OnboardingService.keyOnboardingCompleted: true,
      });
      final controller = await AppController.create(
        loadAssets: false,
        enableOnboardingGate: false,
        enableAutoUpdateCheck: false,
      );
      addTearDown(controller.dispose);
      controller.loginViewModel.setAuthenticatedForTest(true);
      final file = File('${dir.path}/picked.png');
      await tester.runAsync(
        () async => file.writeAsBytesSync(await _blackPng()),
      );
      final vm = controller.settingsViewModel;
      await vm.update(
        vm.settings.copyWith(
          themeMode: ThemeMode.light,
          liquidGlass: liquidGlass,
          backgroundImagePath: file.path,
          backgroundOpacity: 0.8,
        ),
      );
      await tester.pumpWidget(NjustScheduleApp(controller: controller));
      for (var i = 0; i < 20 && pictures().evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(pictures(), findsOneWidget);
      final opacity = tester.widget<RawImage>(pictures()).color!.a;
      expect(opacity, inExclusiveRange(0.1, 0.4),
          reason: 'a black picture is toned down on the light theme');

      // A new opacity must reach the screen, not only the widget tree.
      Future<Color> cornerPixel() async => (await tester.runAsync(() async {
            final boundary = tester.firstRenderObject<RenderRepaintBoundary>(
              find.ancestor(
                of: pictures(),
                matching: find.byType(RepaintBoundary),
              ),
            );
            final image = await boundary.toImage();
            final data = (await image.toByteData())!;
            return Color(0xFF000000 | data.getUint32(0) >> 8);
          }))!;
      final strong = await cornerPixel();
      await vm.update(vm.settings.copyWith(backgroundOpacity: 0.05));
      await tester.pumpAndSettle();
      final faint = await cornerPixel();
      expect(
        faint.computeLuminance(),
        greaterThan(strong.computeLuminance() + 0.05),
      );

      await tester.tap(find.text('设置').last);
      await tester.pumpAndSettle();
      expect(pictures(), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('选择背景图片'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('已设置'), findsOneWidget);
      expect(find.textContaining('picked.png'), findsNothing);

      // Pages opened on top draw the picture themselves.
      final context = tester.element(find.text('选择背景图片'));
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const DonatePage()),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DonatePage), findsOneWidget);
      expect(pictures(), findsOneWidget);
      final scaffold = tester.element(
        find.descendant(
          of: find.byType(DonatePage),
          matching: find.byType(AppBar),
        ),
      );
      expect(Theme.of(scaffold).scaffoldBackgroundColor, Colors.transparent);

      await vm.update(vm.settings.copyWith(clearBackgroundImage: true));
      await tester.pumpAndSettle();
      expect(pictures(), findsNothing);
      expect(
        Theme.of(scaffold).scaffoldBackgroundColor,
        isNot(Colors.transparent),
      );
    });
  }

  test('files: copies the picture and only deletes its own copies', () async {
    TestWidgetsFlutterBinding.ensureInitialized()
        .defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => dir.path,
        );
    final gallery = File('${dir.path}/gallery.jpg')..writeAsBytesSync([9]);
    final first = await io.saveBackgroundImage(
      Uint8List.fromList([1, 2]),
      replacing: gallery.path,
    );
    expect(await io.readBackgroundImage(first), [1, 2]);
    expect(gallery.existsSync(), isTrue);

    final second = await io.saveBackgroundImage(
      Uint8List.fromList([3]),
      replacing: first,
    );
    expect(await io.readBackgroundImage(first), isNull);
    expect(await io.readBackgroundImage(second), [3]);
    await io.deleteBackgroundImage(second);
    expect(await io.readBackgroundImage(second), isNull);
  });

  test('browser: keeps the picture in local storage', () async {
    SharedPreferences.setMockInitialValues({});
    final path = await web.saveBackgroundImage(Uint8List.fromList([1, 2]));
    expect(await web.readBackgroundImage(path), [1, 2]);
    await web.deleteBackgroundImage(path);
    expect(await web.readBackgroundImage(path), isNull);
  });
}
