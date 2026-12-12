import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/widgets/release_notes_view.dart';

// Same shape as the body tool/release/build_release_meta.py publishes.
const _body = '''### JJYY课表 v2.0.6 更新内容（教师 / 开课查询重写）
- 教师查询改为按**教务系统**的教师名单精确查找
- 开课查询修正查询条件

### APK 校验 (SHA-256)
```text
1994d4d88271b0f57ad42943f28f5838e661c479d5ab6d8a4fd8b1d2c6d8d970  app-arm64-v8a-release.apk
```''';

void main() {
  test('parses headings and bullets, drops markers and the checksum section',
      () {
    final blocks = parseReleaseNotes(_body);

    expect(blocks, [
      (kind: ReleaseNoteKind.heading, text: 'JJYY课表 v2.0.6 更新内容（教师 / 开课查询重写）'),
      (kind: ReleaseNoteKind.bullet, text: '教师查询改为按教务系统的教师名单精确查找'),
      (kind: ReleaseNoteKind.bullet, text: '开课查询修正查询条件'),
    ]);
  });

  test('keeps sections after the checksum and plain paragraphs', () {
    final blocks = parseReleaseNotes(
      '### SHA-256\n```\nabc\n```\n## Notes\nPlain line with `code`\r\n* star item',
    );

    expect(blocks, [
      (kind: ReleaseNoteKind.heading, text: 'Notes'),
      (kind: ReleaseNoteKind.paragraph, text: 'Plain line with code'),
      (kind: ReleaseNoteKind.bullet, text: 'star item'),
    ]);
  });

  testWidgets('shows no raw markdown symbols or hashes', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ReleaseNotesView(markdown: _body)),
      ),
    );

    expect(find.textContaining('###'), findsNothing);
    expect(find.textContaining('```'), findsNothing);
    expect(find.textContaining('1994d4d8'), findsNothing);
    expect(find.text('开课查询修正查询条件'), findsOneWidget);
    expect(find.text('•  '), findsNWidgets(2));
  });
}
