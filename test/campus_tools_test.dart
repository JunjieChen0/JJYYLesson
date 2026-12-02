import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:njust_schedule/models/lost_found_item.dart';
import 'package:njust_schedule/services/njust_ehall_service.dart';
import 'package:njust_schedule/services/njust_jwc_service.dart';
import 'package:njust_schedule/services/njust_session.dart';

void main() {
  group('NjustJwcService empty classroom & teaching calendar parsers', () {
    test('parseClassroomQueryMeta extracts semesters and NJUST campuses', () {
      const html = '''
<html><body>
<select name="xnxqh" id="xnxqh">
  <option value="2026-2027-1" selected="selected">2026-2027-1</option>
  <option value="2025-2026-2">2025-2026-2</option>
</select>
<select id="xqid" name="xqid">
  <option value="">-请选择-</option>
  <option value="4y">江阴校区</option>
  <option value="01">孝陵卫</option>
</select>
</body></html>
''';
      final meta = NjustJwcService.parseClassroomQueryMeta(html);
      expect(meta.selectedSemester, '2026-2027-1');
      expect(meta.semesters, ['2026-2027-1', '2025-2026-2']);
      expect(meta.campuses.map((c) => '${c.id}:${c.name}').toList(), [
        '4y:江阴校区',
        '01:孝陵卫',
      ]);
    });

    test('parseBuildingsJson parses NJUST getJxlByAjax building options', () {
      const jsonStr =
          '[{"dm":"001","dmmc":"第一教学楼"},{"dm":"004","dmmc":"第四教学楼"},{"dm":"","dmmc":"无效"}]';
      final buildings = NjustJwcService.parseBuildingsJson(jsonStr);
      expect(buildings.length, 2);
      expect(buildings[0].id, '001');
      expect(buildings[0].name, '第一教学楼');
      expect(buildings[1].id, '004');
      expect(buildings[1].name, '第四教学楼');
    });

    test('parseClassroomTimetableHtml extracts free vs occupied big sections & capacity', () {
      const html = '''
<html><body>
<table id="kbtable">
  <tr>
    <th>教室</th>
    <th>第一大节(1-3)</th>
    <th>第二大节(4-5)</th>
    <th>第三大节(6-7)</th>
    <th>第四大节(8-10)</th>
    <th>第五大节(11-13)</th>
  </tr>
  <tr>
    <td>Ⅳ-A303(120)</td>
    <td>软件工程 宋巍</td>
    <td>&nbsp;</td>
    <td>计算机组成原理</td>
    <td></td>
    <td>&nbsp;</td>
  </tr>
  <tr>
    <td>致远C201(80)</td>
    <td></td>
    <td>&nbsp;</td>
    <td>&nbsp;</td>
    <td>&nbsp;</td>
    <td>大学生心理健康</td>
  </tr>
</table>
</body></html>
''';
      final rooms = NjustJwcService.parseClassroomTimetableHtml(
        html,
        targetWeekday: 2,
      );
      expect(rooms.length, 2);

      expect(rooms[0].name, 'Ⅳ-A303');
      expect(rooms[0].capacity, 120);
      expect(rooms[0].isFreeForRange(1, 3), isFalse);
      expect(rooms[0].isFreeForRange(4, 5), isTrue);
      expect(rooms[0].isFreeForRange(6, 7), isFalse);
      expect(rooms[0].isFreeForRange(8, 10), isTrue);
      expect(rooms[0].isFreeForRange(11, 13), isTrue);

      expect(rooms[1].name, '致远C201');
      expect(rooms[1].capacity, 80);
      expect(rooms[1].isFreeForRange(1, 3), isTrue);
      expect(rooms[1].isFreeForRange(11, 13), isFalse);
    });

    test('parseJxzlCalendarHtml parses semester list, weeks, dates, and remarks', () {
      const html = '''
<html><body>
<select name="xnxq01id">
  <option value="2026-2027-1" selected="selected">2026-2027-1</option>
  <option value="2025-2026-2">2025-2026-2</option>
</select>
<table id="kbtable">
  <tr><th>周次</th><th>一</th><th>二</th><th>三</th><th>四</th><th>五</th><th>六</th><th>日</th><th>备注</th></tr>
  <tr>
    <td>第1周</td>
    <td title="2026-08-31">31</td>
    <td title="2026-09-01">1</td>
    <td title="2026-09-02">2</td>
    <td title="2026-09-03">3</td>
    <td title="2026-09-04">4</td>
    <td title="2026-09-05">5</td>
    <td title="2026-09-06">6</td>
    <td>新生报到</td>
  </tr>
  <tr>
    <td>第2周</td>
    <td title="2026-09-07">7</td>
    <td title="2026-09-08">8</td>
    <td title="2026-09-09">9</td>
    <td title="2026-09-10">10</td>
    <td title="2026-09-11">11</td>
    <td title="2026-09-12">12</td>
    <td title="2026-09-13">13</td>
    <td></td>
  </tr>
</table>
</body></html>
''';
      final cal = NjustJwcService.parseJxzlCalendarHtml(html);
      expect(cal.semester, '2026-2027-1');
      expect(cal.availableSemesters, ['2026-2027-1', '2025-2026-2']);
      expect(cal.firstWeekMonday, DateTime(2026, 8, 31));
      expect(cal.weeks.length, 2);
      expect(cal.weeks[0].weekNumber, 1);
      expect(cal.weeks[0].remark, '新生报到');
      expect(cal.weeks[1].startDate, DateTime(2026, 9, 7));
      expect(cal.weeks[1].endDate, DateTime(2026, 9, 13));
    });
  });

  group('NjustEhallService Lost & Found client', () {
    test('bootstraps session via appShow and loads categories, items, detail, and photo bytes', () async {
      final pngBytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2, 3]);
      final seenUrls = <String>[];
      String? capturedSearchText;
      String? capturedType;

      final client = MockClient((req) async {
        final u = req.url.toString();
        seenUrls.add(u);
        if (u.contains('/appShow')) {
          return http.Response(
            '<html><script>basePath="/publicappnew/sys/swzlxt";</script></html>',
            200,
            headers: {
              'content-type': 'text/html; charset=utf-8',
              'set-cookie': '_WEU=mock_weu_token; Path=/publicappnew/sys/swzlxt',
            },
          );
        }
        if (u.contains('getAllItemTypes.do')) {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'datas': {
                  'code': {
                    'rows': [
                      {'id': 'WP_YKT', 'name': '一卡通'},
                      {'id': 'WP_DZSM', 'name': '电子数码'},
                    ],
                  },
                },
              }),
            ),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (u.contains('getLostItems.do')) {
          capturedSearchText = req.bodyFields['searchText'];
          capturedType = req.bodyFields['type'];
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'total': 1,
                'items': [
                  {
                    'WID': 'wid_001',
                    'BT': '四工A303捡到水杯',
                    'WPMS': '白色保温杯，放在第一排讲台',
                    'FBSJ': '2026-12-01 10:08:31.0',
                    'WPZP': '1796088903806401',
                  },
                ],
              }),
            ),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (u.contains('zl_select.do')) {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'datas': {
                  'zl_select': {
                    'rows': [
                      {
                        'WID': 'wid_001',
                        'BT': '四工A303捡到水杯',
                        'WPMS': '白色保温杯，放在第一排讲台',
                        'WPLX_DISPLAY': '其他',
                        'LQDD': '线下联系自取',
                        'LXRXM': '张同学',
                        'LXFSLX_DISPLAY': 'QQ',
                        'LXFS': '123456789',
                        'WPZP': '1796088903806401',
                        'FBSJ': '2026-12-01 10:08:31',
                      },
                    ],
                  },
                },
              }),
            ),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (u.contains('getUploadedAttachment/')) {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'items': [
                  {'fileUrl': '/publicappnew/sys/emapcomponent/file/img1.jpg'},
                ],
              }),
            ),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (u.contains('itemPicShow/') || u.contains('img1.jpg')) {
          return http.Response.bytes(
            pngBytes,
            200,
            headers: const {'content-type': 'image/png'},
          );
        }
        return http.Response('Not found', 404);
      });

      final session = NjustSession(client: client);
      addTearDown(session.dispose);
      final service = NjustEhallService(session);

      final cats = await service.fetchCategories();
      expect(cats.map((c) => c.id).toList(), ['all', 'WP_YKT', 'WP_DZSM']);

      final page = await service.fetchItems(
        postType: LostFoundPostType.found,
        itemType: 'all',
        searchText: '水杯  四工',
      );
      expect(capturedType, 'zl');
      expect(capturedSearchText, '水杯,四工');
      expect(page.total, 1);
      expect(page.items.length, 1);
      expect(page.items.first.title, '四工A303捡到水杯');
      expect(page.items.first.publishTime, '2026-12-01 10:08:31');

      final detail = await service.fetchItemDetail(page.items.first);
      expect(detail.contactName, '张同学');
      expect(detail.contactInfo, '123456789');
      expect(detail.contactType, 'QQ');
      expect(detail.pickupLocation, '线下联系自取');
      expect(
        detail.attachmentUrls,
        ['http://ehall.njust.edu.cn/publicappnew/sys/emapcomponent/file/img1.jpg'],
      );

      final bytes = await service.fetchItemPhotoBytes(detail.photoToken);
      expect(bytes, pngBytes);
      expect(seenUrls.any((u) => u.contains('appShow?appId=4672504622173902')), isTrue);
    });
  });
}
