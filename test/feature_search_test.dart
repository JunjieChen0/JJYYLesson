import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/l10n/l10n.dart';
import 'package:njust_schedule/views/custom_courses_page.dart';
import 'package:njust_schedule/views/features_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const field = ValueKey('feature_search_field');

  Future<void> search(WidgetTester tester, String query) async {
    await tester.enterText(find.byKey(field), query);
    await tester.pumpAndSettle();
  }

  testWidgets('search finds features by everyday words and opens them', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = await AppController.create(loadAssets: false);
    addTearDown(controller.dispose);
    var settingsOpened = 0;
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
          home: FeaturesPage(onOpenSettings: () => settingsOpened++),
        ),
      ),
    );
    await tester.pumpAndSettle();
    const mapCard = ValueKey('feature_card_map');
    expect(find.byKey(mapCard), findsOneWidget);

    const expected = {
      '自习': '空教室查询',
      '评课': '教学评价',
      '小组件': '桌面小组件',
      '静音': '桌面小组件',
      '待办': '日程与待办',
      '壁纸': '导出课表图片 / 壁纸',
      '打赏': '支持作者',
      'BACKUP': '教务同步与本地备份',
      '课程 添加': '自定义课程与调课',
      // Words that are only in the text on the card.
      'webvpn': '服务导航黄页',
      '二维码': '好友空闲对比',
    };
    for (final MapEntry(key: query, value: title) in expected.entries) {
      await search(tester, query);
      expect(find.widgetWithText(ListTile, title), findsOneWidget,
          reason: query);
      expect(find.byKey(mapCard), findsNothing);
    }

    await search(tester, '换主题');
    await tester.tap(find.widgetWithText(ListTile, '设置与外观'));
    expect(settingsOpened, 1);

    await search(tester, '没有这个功能');
    expect(find.textContaining('没有找到相关功能'), findsOneWidget);

    await search(tester, '调课');
    expect(find.text('课表 › 更多操作'), findsOneWidget);
    await tester.tap(find.widgetWithText(ListTile, '自定义课程与调课'));
    await tester.pumpAndSettle();
    expect(find.byType(CustomCoursesPage), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('清空搜索'));
    await tester.pumpAndSettle();
    expect(find.byKey(mapCard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
