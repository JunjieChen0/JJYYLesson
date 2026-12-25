import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:njust_schedule/models/student_leave_models.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/services/student_affairs_client.dart';
import 'package:njust_schedule/services/student_leave_service.dart';
import 'package:njust_schedule/utils/html_text.dart';

import 'student_affairs_fake_server.dart';

void main() {
  late FakeStudentAffairs server;
  late NjustSession session;
  late StudentAffairsClient client;
  late StudentLeaveService service;

  setUp(() {
    server = FakeStudentAffairs();
    session = NjustSession(client: server.client);
    client = StudentAffairsClient(session, client: server.client);
    service = StudentLeaveService(client);
  });

  const county = LeaveArea(code: '320508', name: '姑苏区', fullName: '江苏省苏州市姑苏区');
  const city = LeaveArea(code: '320500', name: '苏州市', fullName: '江苏省苏州市');
  const province = LeaveArea(code: '320000', name: '江苏省', fullName: '江苏省');

  LeaveRequest request({
    DateTime? begin,
    DateTime? end,
    DateTime? outBegin,
    DateTime? outEnd,
    List<LeaveArea> destination = const [province, city, county],
    List<LeaveMaterial> materials = const [],
  }) {
    final from = begin ?? DateTime(2026, 12, 26, 8);
    final to = end ?? DateTime(2026, 12, 27, 22, 30);
    return LeaveRequest(
      phone: '13800000000',
      typeCode: 'QJYY001',
      beginsAt: from,
      endsAt: to,
      reason: '原因',
      guardianName: '甲',
      guardianPhone: '025-84315000',
      toldGuardian: true,
      destination: destination,
      address: '某路 1 号',
      outBeginsAt: outBegin ?? from,
      outEndsAt: outEnd ?? to,
      trip: '行程',
      contact: '乙',
      contactRelation: '朋友',
      contactPhone: '13900000000',
      materials: materials,
    );
  }

  group('sign-in', () {
    test('parallel requests share one sign-in; nothing secret is logged',
        () async {
      final home = await client.loadHome();
      expect(server.logins, 1);
      expect(home.groups.single.functions, hasLength(3));
      expect(home.todos!.single.count, 2);
      expect(home.notices!.single.isRead, isFalse);
      final log = session.log.exportText();
      expect(log, isNot(contains('ST-secret')));
      expect(log, isNot(contains('token-1')));
      expect(log, isNot(contains('student-1')));
    });

    test('an expired token is renewed once', () async {
      await client.loadHome();
      server.tokenExpired = true;
      await service.loadOverview();
      expect(server.logins, 2);
    });

    test('a token that keeps failing asks for a campus sign-in', () async {
      server.overrides['service/list'] =
          () => FakeStudentAffairs.json(null, code: '401', status: 401);
      await expectLater(client.loadHome(), throwsA(isA<IdsLoginException>()));
      expect(server.logins, 2);
    });

    test('other account types are refused', () async {
      server.userType = 'TEACHER';
      await expectLater(client.signIn(), throwsA(isA<XgApiException>()));
    });

    test('a failing part leaves the rest of the home page', () async {
      server.overrides['work-alert/business/list-own-all'] =
          () => http.Response('<html>', 502);
      final home = await client.loadHome();
      expect(home.todos, isNull);
      expect(home.notices, isNotNull);
    });
  });

  test('records follow the school rules', () {
    LeaveRecord parse(Map<String, dynamic> json) => LeaveRecord.fromJson(json);
    expect(parse({'flowCurrMsg': '审批通过'}).state, LeaveState.approved);
    expect(parse({'flowCurrMsg': '审批未通过'}).state, LeaveState.refused);
    expect(parse({'flowCurrMsg': '辅导员打回'}).state, LeaveState.returned);
    expect(parse({'flowCurrMsg': '等待学院审批'}).state, LeaveState.waiting);
    expect(
      parse({'isReportBack': 0, 'isApplyReportBack': 1}).status,
      '申请销假',
    );
    expect(parse({'flowNextNodeOperateRole': 'XS01'}).canEdit, isTrue);
    expect(parse({'canCancel': null}).canCancel, isFalse);
  });

  test('leaving the city is worked out like the school form', () {
    const path = [province, city, county];
    LeaveConfig config(Object? address, {bool on = true}) =>
        LeaveConfig.fromJson({
          'needRecognition': on,
          'recognition': [
            {'campusNo': 'NJ', 'address': address},
          ],
        });
    final inside = jsonEncode([
      {'regionCode': '320508'},
    ]);
    final elsewhere = jsonEncode([
      {'regionCode': '320102'},
    ]);
    expect(config(null).isLeavingCity('NJ', path), isFalse);
    expect(config(inside).isLeavingCity('NJ', path), isFalse);
    expect(config(elsewhere).isLeavingCity('NJ', path), isTrue);
    expect(config(elsewhere).isLeavingCity('other', path), isFalse);
    expect(config(elsewhere).isLeavingCity('', path), isTrue);
    expect(config(elsewhere, on: false).isLeavingCity('NJ', path), isFalse);
  });

  test('times are checked', () {
    final now = DateTime(2026, 12, 26, 7);
    String? check(LeaveRequest value, [LeaveConfig config = const LeaveConfig()]) =>
        StudentLeaveService.checkTimes(value, config, now: now);
    final begin = DateTime(2026, 12, 26, 8);
    expect(check(request()), isNull);
    expect(check(request(end: begin)), isNotNull);
    expect(check(request(outEnd: DateTime(2026, 12, 28))), isNotNull);
    expect(check(request(outBegin: DateTime(2026, 12, 26, 7))), isNotNull);
    const strict = LeaveConfig(needsAdvance: true, advanceHours: 2);
    expect(check(request(), strict), contains('2'));
    expect(
      check(request(begin: DateTime(2026, 12, 26, 9)), strict),
      isNull,
    );
  });

  test('sends the same fields as the school form', () async {
    final form = await service.loadForm();
    expect(form.types.single.name, '事假');
    await service.submit(
      request(
        materials: [
          const LeaveMaterial(name: 'a.jpg', bytes: [1, 2, 3]),
        ],
      ),
      form,
      signature: Uint8List.fromList([9, 9]),
    );

    final upload = server.to('protected-file-upload').single;
    expect(upload.headers['content-type'], startsWith('multipart/form-data'));
    final text = latin1.decode(upload.bodyBytes);
    expect(text, contains('name="files"; filename="a.jpg"'));

    final apply = server.to('leaveInfo/apply').single;
    expect(apply.method, 'POST');
    expect(apply.headers['H-Zove-AppKey'], 'zovecenter-saip-xg-app-leave');
    expect(apply.headers['H-Zove-UserLevel'], 'XS');
    final body = jsonDecode(apply.body) as Map<String, dynamic>;
    expect(body['handleType'], 'XS01');
    final info = body['leaveInfoReqDto'] as Map<String, dynamic>;
    final group = info['attachmentGroupUuid'] as String;
    expect(group, matches(RegExp(r'^[0-9a-f]{12}4[0-9a-f]{19}$')));
    expect(text, contains(group));
    expect(info, {
      'uuid': '',
      'schoolTerm': '2026-1',
      'beginYear': 2026,
      'endYear': 2027,
      'termNo': 1,
      'leaveType': 'QJYY001',
      'leaveTypeName': '',
      'leaveReason': '原因',
      'leaveBeginTime': '2026-12-26 08:00',
      'leaveEndTime': '2026-12-27 22:30',
      'leaveDays': 1,
      'leaveHours': 14,
      'leaveMinutes': 30,
      'isToldGuarder': 1,
      'guarderName': '甲',
      'guarderTel': '025-84315000',
      'mobileNumber': '13800000000',
      'isOut': 1,
      'attachmentGroupUuid': group,
      'flowCurrMsg': '',
      'flowCurrNodeOperateRole': 'XS01',
      'flowNextNodeOperateRole': '',
      'oldLeaveUuid': '',
      'isLeaveCity': 0,
      'signatureAttachmentUuid': '',
      'signatureAttachmentBase64': 'data:image/png;base64,CQk=',
    });
    expect(body['leaveOutInfoReqDto'], {
      'uuid': '',
      'leaveUuid': '',
      'outProvince': '江苏省',
      'outProvinceCode': '320000',
      'outCity': '苏州市',
      'outCityCode': '320500',
      'outCounty': '姑苏区',
      'outCountyCode': '320508',
      'outDetailAddress': '某路 1 号',
      'outLocation': '江苏省苏州市姑苏区',
      'outLocationCode': '320508',
      'outAddress': '江苏省苏州市姑苏区某路 1 号',
      'outLeaveTime': '2026-12-26 08:00',
      'outBackTime': '2026-12-27 22:30',
      'outTrips': '行程',
      'outContacts': '乙',
      'outContactsRelationship': '朋友',
      'outContactsTel': '13900000000',
    });
  });

  test('an unclear answer is not reported as a failure', () async {
    final form = await service.loadForm();
    for (final broken in <http.Response Function()>[
      () => http.Response('<html>', 502),
      () => throw TimeoutException('slow'),
      () => throw http.ClientException('reset'),
    ]) {
      server.overrides['leaveInfo/apply'] = broken;
      await expectLater(
        service.submit(request(), form),
        throwsA(isA<LeaveOutcomeUnknown>()),
      );
    }
    server.overrides['leaveInfo/apply'] =
        () => FakeStudentAffairs.json(null, code: '10000');
    await expectLater(
      service.submit(request(), form),
      throwsA(isA<XgApiException>()),
    );
  });

  test('a failed upload stops before the request is sent', () async {
    final form = await service.loadForm();
    server.overrides['protected-file-upload'] =
        () => http.Response('<html>', 502);
    await expectLater(
      service.submit(
        request(materials: [const LeaveMaterial(name: 'a.jpg', bytes: [1])]),
        form,
      ),
      throwsA(isA<XgApiException>()),
    );
    expect(server.to('leaveInfo/apply'), isEmpty);
  });

  test('the form stays closed while the school does not accept requests',
      () async {
    server.applyFlag = 'COMMITTED';
    await expectLater(service.loadForm(), throwsA(isA<XgApiException>()));
  });

  test('the length limit is asked only when the school uses one', () async {
    expect(await service.checkLimit(request(), await service.loadForm()), isNull);
    server.config = {...server.config, 'needLimitTime': true};
    expect(
      await service.checkLimit(request(), await service.loadForm()),
      contains('7'),
    );
  });

  test('withdrawing names the request', () async {
    await service.cancel('leave-1');
    final request = server.to('leaveInfo/remove').single;
    expect(request.method, 'DELETE');
    expect(jsonDecode(request.body), {
      'uuidList': ['leave-1'],
    });
  });

  test('html becomes readable text', () {
    const html = '<div><p>一\n <b>二</b></p><p>三<br>四</p>'
        '<style>p{}</style><script>x</script>'
        '<a href="https://a.example/">甲</a><a href="javascript:x">乙</a></div>';
    expect(htmlToText(html), '一 二\n三\n四\n甲乙');
    expect(htmlLinks(html).single.uri, Uri.parse('https://a.example/'));
    expect(htmlHasImages(html), isFalse);
    expect(htmlHasImages('<table><tr><td>一</td></tr></table>'), isFalse);
    expect(htmlHasImages('<p><img src="x"></p>'), isTrue);
  });
}
