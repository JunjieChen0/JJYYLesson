import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:njust_schedule/models/lost_found_item.dart';
import 'package:njust_schedule/models/teaching_calendar.dart';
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

    test('fetchClassroomQueryMeta does not false-positive on nav menu 教学评价', () async {
      const realKbxxHtml = '''
<html><body>
<ul>
  <li title="教学评价"><a href="/njlgdx/xspj/xspj_find.do">教学评价</a></li>
</ul>
<form action="/njlgdx/kbcx/kbxx_classroom_ifr" id="Form1">
  <select name="xnxqh" id="xnxqh">
    <option value="2026-2027-1" selected="selected">2026-2027-1</option>
  </select>
  <select id="xqid" name="xqid">
    <option value="01">孝陵卫</option>
    <option value="4y">江阴校区</option>
  </select>
</form>
</body></html>
''';
      final client = MockClient((req) async {
        return http.Response.bytes(
          utf8.encode(realKbxxHtml),
          200,
          headers: const {'content-type': 'text/html; charset=utf-8'},
        );
      });
      final session = NjustSession(client: client);
      addTearDown(session.dispose);
      final jwc = NjustJwcService(session);

      final meta = await jwc.fetchClassroomQueryMeta();
      expect(meta.selectedSemester, '2026-2027-1');
      expect(meta.campuses.length, 2);
    });

    test('assertValidJwcPageForTest still rejects genuine eval block page', () {
      const blockedHtml = '''
<html><body>
<div class="alert">您有未评教课程，请先评教后再查询。</div>
</body></html>
''';
      expect(
        () => NjustJwcService.assertValidJwcPageForTest(
          blockedHtml,
          pageLabel: '空教室查询',
        ),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('教学评价'),
          ),
        ),
      );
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

    test('parseClassroomTimetableHtml handles NJUST 010203..111213 headers', () {
      const html = '''
<html><body>
<table id="kbtable">
  <tr>
    <th rowspan="2">教室</th>
    <th colspan="5">星期三</th>
  </tr>
  <tr>
    <th>010203节</th>
    <th>0405节</th>
    <th>0607节</th>
    <th>080910节</th>
    <th>111213节</th>
  </tr>
  <tr>
    <td>二教-201(90)</td>
    <td>&nbsp;</td>
    <td>高等数学</td>
    <td>&nbsp;</td>
    <td>大学物理</td>
    <td>&nbsp;</td>
  </tr>
</table>
</body></html>
''';
      final rooms = NjustJwcService.parseClassroomTimetableHtml(
        html,
        targetWeekday: 3,
      );
      expect(rooms.length, 1);
      expect(rooms.first.name, '二教-201');
      expect(rooms.first.isFreeForRange(1, 3), isTrue);
      expect(rooms.first.isFreeForRange(4, 5), isFalse);
      expect(rooms.first.isFreeForRange(6, 7), isTrue);
      expect(rooms.first.isFreeForRange(8, 10), isFalse);
      expect(rooms.first.isFreeForRange(11, 13), isTrue);
    });

    test('parseFreeClassroomsJsjyHtml parses jsjy_query2 #dataList rows', () {
      const html = '''
<html><body>
<table id="dataList">
  <tr>
    <th>序号</th>
    <th>教室名称</th>
    <th>座位数</th>
    <th>所属教学楼</th>
  </tr>
  <tr>
    <td>1</td>
    <td>Ⅳ-B102</td>
    <td>150</td>
    <td>第四教学楼</td>
  </tr>
  <tr>
    <td>2</td>
    <td>致知205(60)</td>
    <td>60</td>
    <td>致知楼</td>
  </tr>
</table>
</body></html>
''';
      final rooms = NjustJwcService.parseFreeClassroomsJsjyHtml(
        html,
        freeStartSection: 4,
        freeEndSection: 5,
      );
      expect(rooms.length, 2);
      expect(rooms[0].name, 'Ⅳ-B102');
      expect(rooms[0].capacity, 150);
      expect(rooms[0].buildingName, '第四教学楼');
      expect(rooms[0].fromFreeQuery, isTrue);
      expect(rooms[0].isFreeForRange(4, 5), isTrue);
      expect(rooms[0].isFreeForRange(1, 3), isFalse);
      expect(rooms[1].name, '致知205');
      expect(rooms[1].capacity, 60);
    });

    test('parseJxzlCalendarHtml & TeachingCalendarData JSON round-trip', () {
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

      final restored = TeachingCalendarData.fromJson(
        jsonDecode(jsonEncode(cal.toJson())) as Map<String, dynamic>,
      );
      expect(restored.semester, cal.semester);
      expect(restored.availableSemesters, cal.availableSemesters);
      expect(restored.firstWeekMonday, cal.firstWeekMonday);
      expect(restored.weeks.length, 2);
      expect(restored.weeks.first.remark, '新生报到');
    });
  });

  group('NjustEhallService Lost & Found client', () {
    test('bootstraps HTTPS mobile entry and loads items, detail, and photo', () async {
      final pngBytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2, 3]);
      final seenUrls = <String>[];
      String? capturedSearchText;
      String? capturedType;

      // The school refuses this until the routes were asked for.
      var isAllowed = false;
      final client = MockClient((req) async {
        final u = req.url.toString();
        seenUrls.add(u);
        if (u.contains('mobile/lostFound/index.html')) {
          return http.Response(
            '<html><title>失物招领</title></html>',
            200,
            headers: {
              'content-type': 'text/html; charset=utf-8',
              'set-cookie': '_WEU=mock_weu_token; Path=/publicappnew/sys/swzlxt',
            },
          );
        }
        if (u.contains('swzlxt/index.do')) {
          return http.Response('<html>ok</html>', 200);
        }
        if (u.contains('swzlxt/configSet/noraml/getRouteConfig.do')) {
          isAllowed = true;
          return http.Response('{}', 200);
        }
        if (u.contains('getAllItemTypes') && !isAllowed) {
          return http.Response('', 403);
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
        if (u.contains('api/getLostAndFoundPagiNation.do')) {
          capturedSearchText = req.bodyFields['searchText'];
          capturedType = req.bodyFields['type'];
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'datas': {
                  'rows': [
                    {
                      'WID': 'wid_001',
                      'BT': '四工A303捡到水杯',
                      'WPMS': '白色保温杯，放在第一排讲台',
                      'WPLX': 'WP_QT',
                      'FBSJ': '2026-12-01 10:08:31.0',
                      'WPZP': '1796088903806401',
                    },
                  ],
                  'totalSize': 1,
                },
              }),
            ),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (u.contains('api/getItemDetailById.do')) {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'data': {
                  'WID': 'wid_001',
                  'BT': '四工A303捡到水杯',
                  'WPMS': '白色保温杯，放在第一排讲台',
                  'WPLX_DISPLAY': '其他',
                  'LQDD': '线下联系自取',
                  'LXRXM': '张同学',
                  'LXFSLX': 'LXFS_QQ',
                  'LXFS': '123456789',
                  'WPZP': '1796088903806401',
                  'FBSJ': '2026-12-01 10:08:31',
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
        if (u.contains('img1.jpg')) {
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
      expect(page.items.first.categoryLabel, '其他');
      expect(page.items.first.publishTime, '2026-12-01 10:08:31');

      final detail = await service.fetchItemDetail(page.items.first);
      expect(detail.contactName, '张同学');
      expect(detail.contactInfo, '123456789');
      expect(detail.contactType, 'QQ');
      expect(detail.pickupLocation, '线下联系自取');
      expect(
        detail.attachmentUrls,
        ['https://ehall.njust.edu.cn/publicappnew/sys/emapcomponent/file/img1.jpg'],
      );

      final bytes = await service.fetchItemPhotoBytes(detail.photoToken);
      expect(bytes, pngBytes);
      expect(
        seenUrls.any((u) => u.startsWith('https://ehall.njust.edu.cn/publicappnew/sys/swzlxt/mobile/lostFound/index.html')),
        isTrue,
      );
      expect(seenUrls.any((u) => u.contains('appShow')), isFalse);
    });

    test('replays POST automatically once after CAS 302 redirect dance', () async {
      var listPostCount = 0;
      final client = MockClient((req) async {
        final u = req.url.toString();
        if (u.contains('mobile/lostFound/index.html')) {
          return http.Response('<html>ok</html>', 200);
        }
        if (u.contains('api/getLostAndFoundPagiNation.do')) {
          if (req.method == 'POST') {
            listPostCount++;
            if (listPostCount == 1) {
              return http.Response(
                '',
                302,
                headers: const {
                  'location':
                      'https://ids.njust.edu.cn/authserver/login?service=https://ehall.njust.edu.cn/publicappnew/sys/swzlxt/api/getLostAndFoundPagiNation.do',
                },
              );
            }
            return http.Response.bytes(
              utf8.encode(
                jsonEncode({
                  'total': 1,
                  'items': [
                    {
                      'WID': 'wid_replay',
                      'BT': '二教拾到校园卡',
                      'WPMS': '重放后拉取成功',
                      'FBSJ': '2026-12-01 12:00:00',
                    },
                  ],
                }),
              ),
              200,
              headers: const {'content-type': 'application/json; charset=utf-8'},
            );
          }
          // Redirect target landed as GET after ticket exchange
          return http.Response('<html>session established</html>', 200);
        }
        if (u.startsWith('https://ids.njust.edu.cn/authserver/login')) {
          return http.Response(
            '',
            302,
            headers: const {
              'location':
                  'https://ehall.njust.edu.cn/publicappnew/sys/swzlxt/api/getLostAndFoundPagiNation.do?ticket=ST-MOCK',
            },
          );
        }
        return http.Response('Not found', 404);
      });

      final session = NjustSession(client: client);
      addTearDown(session.dispose);
      final service = NjustEhallService(session);

      final res = await service.fetchItems(postType: LostFoundPostType.found);
      expect(listPostCount, 2);
      expect(res.items.length, 1);
      expect(res.items.first.title, '二教拾到校园卡');
    });

    test('falls back from JFIF error image on mobile API to PC endpoint, and reports readable HTTP error', () async {
      final jpegBytes = Uint8List.fromList([
        0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46, 0x00,
      ]);
      final png502Bytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A]);

      // Case 1: mobile returns JFIF image -> falls back cleanly to PC itemFind/getLostItems.do
      final fallbackClient = MockClient((req) async {
        final u = req.url.toString();
        if (u.contains('mobile/lostFound/index.html') ||
            u.contains('swzlxt/index.do')) {
          return http.Response('<html>ok</html>', 200);
        }
        if (u.contains('api/getLostAndFoundPagiNation.do')) {
          return http.Response.bytes(
            jpegBytes,
            200,
            headers: const {'content-type': 'image/jpeg'},
          );
        }
        if (u.contains('itemFind/getLostItems.do')) {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'total': 1,
                'items': [
                  {
                    'WID': 'pc_fallback_1',
                    'BT': '三教捡到耳机',
                    'WPMS': 'PC接口回退成功',
                    'FBSJ': '2026-12-01 14:15:00',
                  },
                ],
              }),
            ),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response('Not found', 404);
      });

      final session1 = NjustSession(client: fallbackClient);
      addTearDown(session1.dispose);
      final service1 = NjustEhallService(session1);
      final page = await service1.fetchItems(postType: LostFoundPostType.found);
      expect(page.items.length, 1);
      expect(page.items.first.wid, 'pc_fallback_1');

      // Case 2: both mobile (JFIF) and PC (502 PNG) return images -> clean Chinese FormatException, no 'JFIF' leak
      final brokenClient = MockClient((req) async {
        final u = req.url.toString();
        if (u.contains('mobile/lostFound/index.html') ||
            u.contains('swzlxt/index.do')) {
          return http.Response('<html>ok</html>', 200);
        }
        if (u.contains('api/getLostAndFoundPagiNation.do')) {
          return http.Response.bytes(
            jpegBytes,
            200,
            headers: const {'content-type': 'image/jpeg'},
          );
        }
        if (u.contains('itemFind/getLostItems.do')) {
          return http.Response.bytes(
            png502Bytes,
            502,
            headers: const {'content-type': 'image/png'},
          );
        }
        return http.Response('Not found', 404);
      });

      final session2 = NjustSession(client: brokenClient);
      addTearDown(session2.dispose);
      final service2 = NjustEhallService(session2);
      await expectLater(
        () => service2.fetchItems(postType: LostFoundPostType.found),
        throwsA(
          isA<FormatException>()
              .having((e) => e.message, 'message', contains('异常图片响应'))
              .having((e) => e.message, 'message', isNot(contains('JFIF'))),
        ),
      );
    });
  });
}
