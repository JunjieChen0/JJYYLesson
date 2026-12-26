import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/utils/html_blocks.dart';

String _describe(HtmlBlock block) => switch (block) {
      HtmlParagraph() => [
          block.align.name,
          if (block.indent) 'indent',
          for (final run in block.runs) run.bold ? '*${run.text}*' : run.text,
        ].join('|'),
      HtmlTable() => [
          if (block.hasHeader) 'header',
          for (final row in block.rows) row.join(','),
        ].join('|'),
    };

List<String> _parse(String html) => parseHtmlBlocks(html).map(_describe).toList();

void main() {
  test('paragraphs keep their indent, alignment and bold text', () {
    expect(
      _parse('<p>各位同学：</p>'
          '<p style="text-indent:32pt">正文<b>重点</b>\n 结束</p>'
          '<p style="text-indent: 0em">不缩进</p>'
          '<p>\u3000\u3000空格缩进</p>'
          '<h3 align="center">标题</h3>'
          '<p style="text-align:right;text-indent:2em">学生工作处</p>'),
      [
        'start|各位同学：',
        'start|indent|正文|*重点*| 结束',
        'start|不缩进',
        'start|indent|空格缩进',
        'center|*标题*',
        'end|学生工作处',
      ],
    );
  });

  test('alignment and bold are taken from the surrounding elements', () {
    expect(
      _parse('<div style="text-align:center"><p>一</p>'
          '<p style="text-align:left">二</p>'
          '<span style="font-weight:bold">三</span></div>'),
      ['center|一', 'start|二', 'center|*三*'],
    );
  });

  test('line breaks stay inside a paragraph and empty ones disappear', () {
    expect(
      _parse('<p>一<br>二</p><p>&nbsp;</p><p><br></p>三<div>四</div>'
          '<script>x</script><style>p{}</style>'),
      ['start|一\n二', 'start|三', 'start|四'],
    );
  });

  test('a table keeps its rows, with full-width rows as captions', () {
    expect(
      _parse('<p>说明</p><table><tbody>'
          '<tr><td colspan="3"><p><b>甲奖学金</b></p></td></tr>'
          '<tr><td><b>序号</b></td><td><b>学院</b></td><td><b>姓名</b></td></tr>'
          '<tr><td><p>1</p></td><td>示例\n学院</td><td>张三</td></tr>'
          '<tr><td></td><td></td><td></td></tr>'
          '<tr><td colspan="3"><b>乙奖学金</b></td></tr>'
          '<tr><th>序号</th><th>学院</th><th>姓名</th></tr>'
          '<tr><td>1</td><td></td><td>李四</td></tr>'
          '</tbody></table><p>结尾</p>'),
      [
        'start|说明',
        'center|*甲奖学金*',
        'header|序号,学院,姓名|1,示例 学院,张三',
        'center|*乙奖学金*',
        'header|序号,学院,姓名|1,,李四',
        'start|结尾',
      ],
    );
  });

  test('a line break at the start keeps the style of its paragraph', () {
    expect(
      _parse('<p style="text-align:right">学生工作处</p><p><br>附注</p>'
          '<p style="text-align:center"><br>标题</p>'),
      ['end|学生工作处', 'start|附注', 'center|标题'],
    );
  });

  test('a merged cell ends at a full-width row', () {
    expect(
      _parse('<table><tr><td rowspan="3">一组</td><td>甲</td></tr>'
          '<tr><td colspan="2">小标题</td></tr>'
          '<tr><td>乙</td><td>丙</td></tr></table>'),
      ['一组,甲', 'center|小标题', '乙,丙'],
    );
  });

  test('merged cells keep the other cells in their columns', () {
    expect(
      _parse('<table>'
          '<tr><td rowspan="2">一组</td><td>甲</td><td>乙</td></tr>'
          '<tr><td>丙</td><td>丁</td></tr>'
          '<tr><td>二组</td><td colspan="2">戊</td></tr>'
          '<tr><td>三组</td><td>己</td></tr>'
          '</table>'),
      ['一组,甲,乙|,丙,丁|二组,戊,|三组,己,'],
    );
  });

  test('absurd spans do not blow up the table', () {
    final table = parseHtmlBlocks('<table>'
        '<tr><td colspan="999999999" rowspan="999999999">一</td><td>二</td></tr>'
        '<tr><td>三</td><td>四</td></tr></table>').whereType<HtmlTable>().single;
    expect(table.rows.first.length, lessThan(200));
  });

  test('a table that only frames text is read as text', () {
    expect(
      _parse('<table><tr><td><p>一</p><p style="text-indent:2em">二</p>'
          '<table><tr><td>甲</td><td>乙</td></tr></table></td></tr></table>'),
      ['start|一', 'start|indent|二', '甲,乙'],
    );
  });
}
