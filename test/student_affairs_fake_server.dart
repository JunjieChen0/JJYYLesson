import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Stands in for CAS and the student affairs system.
class FakeStudentAffairs {
  bool casSignedIn = true;
  bool tokenExpired = false;
  String userType = 'STUDENT';
  String applyFlag = 'ALLOWED';
  Map<String, dynamic> config = {
    'needLeaveNotice': true,
    'leaveNotice': '<p>请假须知正文</p>',
    'readNoticeTime': 3,
    'needLeavePromise': true,
    'leavePromise': '<p>承诺书正文</p>',
    'needSign': true,
    'needAdvanced': false,
    'needAdvanceHours': 2,
    'needLimitTime': false,
    'needRecognition': true,
    'recognition': [
      {'campusNo': 'NJ', 'address': null},
    ],
    'needRenewal': true,
    'needConfirmation': true,
    'removeLeave': ['INSTRUCTOR', 'APPLY'],
    'leaveMaterial': 'xxx',
  };
  List<Map<String, dynamic>> leaves = [
    {
      'uuid': 'leave-1',
      'leaveTypeName': '事假',
      'leaveReason': '测试原因',
      'leaveBeginTime': '2026-12-26 08:00',
      'leaveEndTime': '2026-12-27 22:00',
      'leaveDays': 1,
      'leaveHours': 14,
      'leaveMinutes': 0,
      'isOut': 1,
      'outAddress': '江苏省苏州市某地',
      'flowCurrMsg': '等待辅导员审批',
      'canCancel': 1,
    },
  ];

  /// Answers for single paths, by the end of the path.
  final overrides = <String, http.Response Function()>{};
  final requests = <http.Request>[];
  int logins = 0;

  late final http.Client client = MockClient(_handle);

  List<http.Request> to(String path) => [
        for (final request in requests)
          if (request.url.path.endsWith(path)) request,
      ];

  static http.Response json(Object? data, {String code = '0', int status = 200}) =>
      http.Response.bytes(
        utf8.encode(jsonEncode({'code': code, 'message': '出错了', 'data': data})),
        status,
      );

  Future<http.Response> _handle(http.Request request) async {
    requests.add(request);
    final url = request.url;
    if (url.host == 'ids.njust.edu.cn') {
      if (!casSignedIn) return http.Response('<form id="pwdFromId">', 200);
      return http.Response('', 302, headers: {
        'location': '${url.queryParameters['service']}?ticket=ST-secret',
      });
    }
    for (final entry in overrides.entries) {
      if (url.path.endsWith(entry.key)) return entry.value();
    }
    if (!url.path.startsWith('/gateway/')) {
      return http.Response('<div id="app"></div>', 200);
    }
    if (url.path.endsWith('xg-agg-pc/cas/login')) {
      logins++;
      tokenExpired = false;
      return json({'token': 'token-$logins', 'manyAccount': false});
    }
    if (tokenExpired || request.headers['H-Zove-Token'] != 'token-$logins') {
      return json(null, code: '401', status: 401);
    }
    final path = url.path.split(RegExp('/mob/|xg-agg-mob/')).last;
    return json(_answer(path));
  }

  Object? _answer(String path) => switch (path) {
        'user/checkUserAndGetUserLevel' => {
            'userLoginType': userType,
            'loginLevels': [
              {
                'levelNo': 'XS',
                'units': [
                  {'unitNo': 'unit-1'},
                ],
              },
            ],
          },
        'user/enterHall' => {'account': 'student-1', 'name': '</script>测试'},
        'service/list' => [
            {
              'tagName': '日常事务',
              'children': [
                {'serviceName': '请假申请', 'serviceUrlMobile': '/leave'},
                {'serviceName': '在读证明', 'serviceUrlMobile': '/enrollmentCertificate'},
                {'serviceName': '91job', 'serviceUrlMobile': 'https://njust.91job.org.cn/x'},
              ],
            },
          ],
        'service/queryUserCollectService' => [
            {'serviceName': '请假申请', 'serviceUrlMobile': '/leave'},
            {'serviceName': '在读证明', 'serviceUrlMobile': '/enrollmentCertificate'},
          ],
        'work-alert/business/list-own-all' => {
            'data': [
              {'title': '临时补助', 'count': 2, 'redirectUrlMobile': '/schoolSubsidy/applyList'},
            ],
          },
        'notice-message/recieved' => {
            'pageInfo': {
              'totalCount': 1,
              'data': [
                {
                  'uuid': 'notice-1',
                  'noticeTitle': '测试通知',
                  'publishedUnit': '学生工作处',
                  'publishedTime': '2026-12-20 10:00:00',
                  'isRead': '0',
                },
              ],
            },
          },
        'my-message/receive-notice-detail/notice-1' => {
            'uuid': 'notice-1',
            'noticeTitle': '测试通知',
            'noticeType': 1,
            'publishedBy': '某老师',
            'publishedTime': '2026-12-20 10:00:00',
            'noticeContent':
                '<p>第一段</p><p>第二段<br>换行 <a href="https://example.com/a">链接</a></p>'
                    '<script>alert(1)</script>',
            'attachments': [
              {'uuid': 'file-1', 'title': '附件一', 'fileExtension': '.pdf'},
            ],
          },
        'leaveConfig/queryLeaveConfig' => config,
        'leaveInfo/personal-statistics' => {
            'leaveQty': 3,
            'leaveDays': 4,
            'leaveHours': 5,
          },
        'leaveInfo/page' => {'data': leaves, 'totalCount': leaves.length},
        'leaveActivity/detail' => {
            'leaveInfoRespDto': {'guarderName': '监护人甲', 'isToldGuarder': 1},
            'leaveOutInfoRespDto': {'outTrips': '测试行程'},
            'applyFormStepInfoList': [
              {'wftypename': '学生', 'handleperson': '测试', 'stepstatus': 1},
            ],
          },
        'leaveInfo/remove' => null,
        'leaveInfo/can-apply' => {'applyFlag': applyFlag},
        'leaveInfo/get-student-info/student-1' => {
            'studentNo': 'student-1',
            'studentName': '测试学生',
            'campusNo': 'NJ',
            'mobilePhone': '13800000000',
            'guarderName': '监护人甲',
            'guarderTel': null,
          },
        'biz-common/system/data-code-list/mulit' => {
            'QJYY': [
              {'dataCode': 'QJYY001', 'dataName': '事假', 'isEnabled': 1},
              {'dataCode': 'QJYY900', 'dataName': '停用类型', 'isEnabled': 0},
            ],
          },
        'biz-common/system/area-list-tree' => [
            {
              'areaCode': '320000',
              'areaName': '江苏省',
              'showName': '江苏省',
              'children': [
                {
                  'areaCode': '320500',
                  'areaName': '苏州市',
                  'showName': '江苏省苏州市',
                  'children': [
                    {
                      'areaCode': '320508',
                      'areaName': '姑苏区',
                      'showName': '江苏省苏州市姑苏区',
                    },
                  ],
                },
              ],
            },
          ],
        'biz-common/term-list' => [
            {'isCurrentTerm': 0, 'schoolTerm': 'old'},
            {
              'isCurrentTerm': 1,
              'schoolTerm': '2026-1',
              'schoolTermName': '2026-2027学年第1学期',
              'beginYear': 2026,
              'endYear': 2027,
              'termNo': 1,
            },
          ],
        'leaveInfo/duration' => {'valid': false, 'limit': 7, 'type': 'SINGLE'},
        'biz-common/protected-file-upload' => ['uploaded'],
        'leaveInfo/apply' => null,
        _ => throw StateError('unexpected request: $path'),
      };
}
