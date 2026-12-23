import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/l10n/l10n.dart';
import 'package:njust_schedule/widgets/app_about_dialog.dart';

void main() {
  testWidgets('the about dialog leads to both payment codes', (tester) async {
    final saved = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('com.junjie.jjyylesson/updater'),
      (call) async {
        saved.add(call);
        return {'saved': true, 'location': ''};
      },
    );
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('zh', 'CN'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: [Locale('zh', 'CN')],
        home: Scaffold(body: AppAboutDialog()),
      ),
    );
    final donate = find.byKey(const ValueKey('about_donate_btn'));
    await tester.ensureVisible(donate);
    await tester.tap(donate);
    await tester.pumpAndSettle();
    expect(find.textContaining('打赏完全自愿'), findsOneWidget);

    await tester.tap(find.text('保存图片'));
    await tester.pumpAndSettle();
    final arguments = saved.single.arguments as Map;
    expect(saved.single.method, 'saveImageToGallery');
    expect(arguments['mimeType'], 'image/png');
    expect((arguments['bytes'] as Uint8List).take(4), [0x89, 0x50, 0x4e, 0x47]);

    await tester.tap(find.text('支付宝'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存图片'));
    await tester.pumpAndSettle();
    expect(saved.length, 2);
    final alipay = saved.last.arguments as Map;
    expect(alipay['fileName'], 'jjyy_alipay_donate.png');
    expect(alipay['bytes'], isNot(equals(arguments['bytes'])));
    expect(find.textContaining('打开支付宝「扫一扫」'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
