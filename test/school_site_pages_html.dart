/// Laid out like the schools' pages, with made-up contents.
library;

String _select(String name, List<(String, String)> options, String selected) =>
    '<select name="$name" id="$name">${[
      for (final (value, label) in options)
        '<option ${value == selected ? 'selected="selected"' : ''} '
            'value="$value">$label</option>',
    ].join()}</select>';

const labTerms = [('t1', '2026-2027-1夏秋学期'), ('t0', '2025-2026春季学期')];

/// What a page shows depends on the form that was sent to it.
({String term, String course}) labChoice(Map<String, String> form) {
  final term = form['ddlxq'] ?? 't1';
  final course = form['__EVENTTARGET'] == 'ddlxq' ? null : form['ddlkc'];
  return (term: term, course: course ?? (term == 't1' ? 'c1' : ''));
}

String _labPage(({String term, String course}) choice, String rows) => '''
<html><body><form method="post" id="Form1">
<input type="hidden" name="__EVENTTARGET" value="">
<input type="hidden" name="__VIEWSTATE" value="state-${choice.term}${choice.course}">
${_select('ddlxq', labTerms, choice.term)}
${_select('ddlkc', choice.term == 't1' ? const [
        ('c1', '[未完成][01234567]示例课程甲:2.5学分8学时'),
        ('c2', '[未完成][07654321]示例课程乙:3学分8学时'),
      ] : const [], choice.course)}
<table id="gvUser" class="gridview_m">$rows</table></form></body></html>''';

String _task(
  int number,
  String name,
  String state, {
  String time = '',
  String due = '',
  String buttons = '',
  String links = '',
}) =>
    '''
<tr><td>$number</td><td>$name</td><td>2<br></td><td>王老师</td>
<td><span id="gvUser_ctl0${number}_lblsj">$time</span>
<span id="gvUser_ctl0${number}_lbrq">$due</span></td>
<td><span id="gvUser_ctl0${number}_lbldd">机房1001</span></td>
<td><span id="gvUser_ctl0${number}_blzt">$state</span><br>$buttons</td>
<td>$links</td></tr>''';

String labTasksHtml(Map<String, String> form) {
  final choice = labChoice(form);
  const head = '<tr><th>编号</th><th>实验名称</th><th>学时</th><th>实验教师</th>'
      '<th>实验时间及报告提交截止日期</th><th>实验地点</th><th>操作</th><th>考核</th></tr>';
  return _labPage(choice, switch (choice.course) {
    'c1' => head +
        _task(
          1,
          '示例实验一',
          '已开课',
          time: '2026-12-30<br>14:00-16:00<br>第18周星期三7-8节',
          due: '<br>(预习:2026-12-29)<br>(实验:2027-01-06)',
          buttons: '<input type="submit" value="进入选课" disabled="disabled">'
              r'<input type="submit" name="gvUser$ctl02$btnhd" value="交流互动">'
              r'<input type="submit" name="gvUser$ctl02$btnpj" value="实验评价">',
          links: r'<a href="javascript:__doPostBack('
              r"'gvUser$ctl02$lbyx','')"
              '">预习报告</a><br><a disabled="disabled">实验报告</a>',
        ) +
        _task(2, '示例实验二', '完成'),
    'c2' => head + _task(1, '乙课实验', '待教师安排'),
    _ => head,
  });
}

String labGradesHtml(Map<String, String> form) => _labPage(
      labChoice(form),
      '<tr><th>课程名称</th><th>[编号]实验项目名称</th><th>实验类型</th><th>学时数</th>'
      '<th>指导教师</th><th>成绩（百分制）</th></tr>'
      '<tr><td rowspan="2">示例课程甲</td><td>[1]示例实验一</td><td>验证性</td>'
      '<td>2</td><td>王老师</td><td><span>92</span></td></tr>'
      '<tr><td>[2]示例实验二</td><td>综合性</td><td>2</td><td>王老师</td>'
      '<td><span>未打成绩</span></td></tr>',
    );

const _pager = r'ctl00$Pager$ddlCurrentPage';

String labRoomsHtml(Map<String, String> form) {
  final page = form[_pager] ?? '1';
  return '''
<html><body><form>
<input type="hidden" name="__EVENTTARGET" value=""><input type="hidden" name="__VIEWSTATE" value="p$page">
<table class="List_T"><tr><td>序号</td><td>所属实验室</td><td>房间名称</td>
<td>实验设备</td><td>预约截止日期</td><td>进入预约</td></tr>
<tr><td>1</td><td><a>示例实验室</a></td><td>房间$page-1</td><td>示波器</td>
<td>2030-12-31</td><td><a href="javascript:x()">进入预约</a></td></tr>
<tr><td>2</td><td><a>示例实验室</a></td><td>房间$page-2</td><td>示波器</td>
<td>2022-07-01</td><td><a disabled="disabled">已过期</a></td></tr></table>
${_select(_pager, const [
        ('1', '1'),
        ('2', '2'),
      ], page).replaceFirst('id="$_pager"', 'id="ctl00_Pager_ddlCurrentPage"')}
</form></body></html>''';
}

String _table(String id, List<String> headings, List<List<String>> rows) => '''
<table id="$id"><thead><tr>${headings.map((h) => '<th>$h</th>').join()}</tr></thead>
<tbody>${rows.isEmpty ? '<tr class="c-data-empty"><th colspan="10">暂无数据</th></tr>' : [
        for (final (index, row) in rows.indexed)
          '<tr data-value="id-$index">'
              '${row.map((cell) => '<td> $cell </td>').join()}</tr>',
      ].join()}</tbody></table>''';

String _badge(String kind, String text) =>
    '<span class="m-badge m-badge--$kind m-badge--wide"> $text </span>';

const innovationHomeHtml = '''
<html><body><ul><li><div class="list-title">2027年大学生创新创业训练计划，拟申报项目级别省级选题日期设置提交时间：2026-12-01 01:00至2027-01-22 23:55</div></li>
<li><div class="list-title">其他内容</div></li></ul></body></html>''';

const _projects = 'c_app_page_index_Declare_table';
const _batch = '2026年大学生创新创业训练计划';

/// The five lists a project shows up in, by path.
final innovationListsHtml = {
  '/Item/Declare/Index': _table(
    _projects,
    ['序号', '项目名称', '项目类型', '一级学科', '二级学科', '所属批次', '状态', '操作'],
    [
      [
        '1', '示例项目<br>${_badge('info', '学生选题')}', '创新训练项目', '工学', '计算机类', //
        _batch, _badge('success', '学校发布项目'),
        '<a href="/Item/Declare/Detail?id=1">查看</a>'
            '<button disabled="">编辑</button>'
            '<a href="/Item/Declare/ExportWord?id=1">导出Word</a>'
            '<a href="/Item/Declare/ExportWord?id=1&amp;fileType=pdf">导出Pdf</a>',
      ],
    ],
  ),
  '/JiHuaShu/Declare/Index': _table(
    _projects,
    ['序号', '项目名称', '项目编号', '项目级别', '项目类型', '所属批次', '状态', '操作'],
    [
      [
        '1', '示例项目', 'N001', '国家级', '创新训练项目', _batch, //
        _badge('danger', '审核未通过'), '<button disabled="">编辑</button>',
      ],
    ],
  ),
  '/JiDuBaoGao/Declare/Index': _table(
    _projects,
    [
      '序号', '项目名称', '项目类型', '项目期限', '项目级别', '第一主持人', '所属批次', '季度报告', //
      '操作',
    ],
    [
      [
        '1', '<span>示例项目</span>', '创新训练项目', '一年期', '国家级', '学生', _batch, //
        '<span>需要提交 <b>3</b> 次</span><br><span>已提交 <b>1</b> 次</span>',
        '<a href="/JiDuBaoGao/Declare/Manage?id=1">管理</a>',
      ],
    ],
  ),
  '/ZhongQi/Declare/Index': _table(
    _projects,
    [
      '序号', '项目名称', '项目编号', '项目级别', '项目类型', '所属批次', '状态', '审核结果', //
      '操作',
    ],
    const [],
  ),
  '/JieTi/Declare/Index': _table(
    _projects,
    [
      '序号', '项目名称', '项目编号', '项目级别', '项目类型', '所属批次', '教师评分', //
      '个人总结的评语', '答辩成绩', '总分', '状态', '是否重修', '操作',
    ],
    [
      [
        '1', '<a href="/x">示例项目</a>', 'N001', '国家级', '创新训练项目', _batch, //
        '0', '', '0', '88.5', _badge('info', '等待提交结题报告'), _badge('success', '否'),
        '<a href="/JieTi/Declare/AddZongJie?itemId=1">填报个人总结</a>',
      ],
    ],
  ),
};

String innovationTopicsHtml(Map<String, String> query) {
  final page = query['pageIndex'] ?? '1';
  final batch = query['BatchID'] ?? 'b1';
  final isEmpty = query['XuanTiName'] == '没有';
  return '''
<html><body><form>
${_select('BatchID', const [('b1', '2027年批次'), ('b0', '2026年批次')], batch)}
${_select('ItemType', const [('', '请选择选题类型'), ('创新训练项目', '创新训练项目')], query['ItemType'] ?? '')}
${_select('ApplyItemLevel', const [('', '请选择'), ('省级', '省级')], query['ApplyItemLevel'] ?? '')}
${_select('XueYuanCode', const [('', '请选择所属学院'), ('06', '示例学院')], query['XueYuanCode'] ?? '')}
</form>
${_table('c_app_page_index_StudentChoose_table', [
        '序号', '选题名称', '选题类型', '一级学科', '二级学科', '拟申报级别', '申报人', //
        '申报人角色', '第一指导教师学院', '状态', '入选情况', '操作',
      ], [
        if (!isEmpty)
          [
            '1', '选题$batch-$page', '创新训练项目', '工学', '计算机类', '省级', //
            '李老师(12345678)', '指导教师', '示例学院', _badge('metal', '未选择'), '',
            '<a href="/XuanTi/StudentChoose/Choose?xuanTiId=g$page">选择选题</a>',
          ],
      ])}
<span>${isEmpty ? '' : '共2页2条记录，当前显示：第 $page 页'}</span></body></html>''';
}

final innovationMaterialsHtml = _table('t', [
  '序号', '主题', '发布日期', //
], [
  [
    '1',
    '<a href="https://bqw.njust.edu.cn:81/CXCY/NJUST/DownloadData/Detail/d1">'
        '示例操作指南</a>',
    '2026-11-17',
  ],
]);

const innovationMaterialHtml = '''
<html><body><div class="c-file--shade"><div>
<a class="c-file--action" href="/DownloadData4Index/DownloadFile4Attachment/f1">下载</a>
<button class="c-file--action"><div class="hidden">
<span data-command="data" data-name="extension" value="pdf"></span>
<span data-command="data" data-name="name" value="示例指南.pdf"></span></div></button>
</div></div></body></html>''';

const labPreviewHtml = '''
<form id="form1"><table>
<tr><td>预习要求</td><td><span id="lblxm">先看 <b>示例指南</b></span></td></tr>
<tr><td>预习附件</td><td><span id="lblyx">
<a href="../upfiles/sybgs/示例指南(第一版).pdf">查看附件</a>
<a href="../upfiles/sybgs/示例代码.zip">查看附件</a>
<a href="https://example.com/upfiles/x.pdf">别处</a></span></td></tr>
<tr><td>预习报告</td><td><input type="file" name="UpFile" id="UpFile"></td></tr>
<tr><td>其他附件</td><td><input type="file" name="UpFile2" id="UpFile2"></td></tr>
<tr><td><input type="submit" name="btnSubmit" id="btnSubmit" value="提 交"></td></tr>
</table></form>''';

String labReportHtml({bool isGraded = false}) {
  final hidden = isGraded ? '' : ' style="display: none;"';
  return '''
<form id="form1"><table>
<tr$hidden><td>项目成绩</td><td><span id="lblxm">91</span></td></tr>
<tr$hidden><td>总成绩</td><td><span id="lblzong">88</span></td></tr>
<tr><td>实验要求</td><td><textarea id="txtYq" name="txtYq">&lt;p&gt;写清步骤&lt;/p&gt;</textarea></td></tr>
<tr><td>报告正文</td><td><textarea id="txtReportText" name="txtReportText">第一行
第二行</textarea></td></tr>
<tr><td>实验报告</td><td><input type="file" id="UpFile" name="UpFile">
<a href="../upfiles/sybgs/2026-2027-1/示例实验报告.pdf">示例实…</a></td></tr>
<tr><td>其他附件</td><td><input type="file" id="UpFile2" name="UpFile2">
<a href="../upfiles/sybgs/2026-2027-1/数据.xlsx">数据</a></td></tr>
<tr><td><span id="lblState">状态:${isGraded ? '已评阅' : '待评阅'}</span></td></tr>
</table></form>''';
}

String labMessagesHtml({bool isEmpty = false}) => '''
<form id="Form1"><table id="gvUser">${isEmpty ? '<tr><td>没有数据记录！！</td></tr>' : '''
<tr><th>主题</th><th>发件人</th><th>时间</th><th></th></tr>
<tr><td>示例消息</td><td>王老师</td><td>2026-12-28</td><td></td></tr>
<tr><td></td><td></td><td></td><td></td></tr>
<tr><td colspan="4"><table>
<tr><td>1</td><td>2</td><td>3</td><td>4</td></tr></table></td></tr>'''}</table></form>''';

/// [chosen] is the number of stars the school has kept for every item.
String labRatingHtml({
  int chosen = 0,
  String size = '1',
  String? book,
  String text = '',
  bool isOpen = true,
}) {
  String radio(String id, String value, String label) =>
      '<td><input type="radio" id="$id" name="rbl1" value="$value"'
      '${value == book ? ' checked="checked"' : ''}>'
      '<label for="$id">$label</label></td>';
  String select(String name, String id) => '<select name="$name" id="$id">'
      '<option value="0">请选择</option>${[
        for (var n = 1; n <= 5; n++)
          '<option value="v$n"${n == chosen ? ' selected="selected"' : ''}>'
              '${'☆' * n}</option>',
      ].join()}</select>';
  return '''
<script>function check() { alert('请选择总体评价'); }</script>
<form id="form1"><input type="hidden" name="__VIEWSTATE" value="rate">
<table>
<tr><td>总体评价</td><td>${select('ddlzong', 'ddlzong')}</td></tr>
<tr><td><input type="hidden" name="Repeater1\$ctl01\$hid" value="7">讲解清晰</td>
<td>${select(r'Repeater1$ctl01$ddlpj', 'Repeater1_ctl01_ddlpj')}</td></tr>
<tr><td>实验</td><td><input type="text" name="tbrs" id="tbrs" value="$size">人／每组</td></tr>
<tr><td>有无教材</td><td><table id="rbl1"><tr>
${radio('rbl1_0', '1', '有')}${radio('rbl1_1', '0', '无')}
</tr></table></td></tr>
<tr><td>对实验项目的评价</td><td><textarea name="tbpjtext" id="tbpjtext">$text</textarea></td></tr>
<tr><td><input type="submit" name="btnSubmit" id="btnSubmit" value="提 交"${isOpen ? '' : ' disabled="disabled"'}></td></tr>
</table></form>''';
}
