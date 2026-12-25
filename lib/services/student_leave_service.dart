import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:intl/intl.dart';

import '../l10n/l10n.dart';
import '../models/student_affairs_models.dart';
import '../models/student_leave_models.dart';
import 'network_error.dart';
import 'student_affairs_client.dart';

/// The request was sent, but whether the school received it is unknown.
class LeaveOutcomeUnknown implements Exception {
  const LeaveOutcomeUnknown();
}

/// Leave records and requests, with the same rules and fields as the
/// school's own form.
class StudentLeaveService {
  StudentLeaveService(this.client, {Random? random})
      : _random = random ?? Random.secure();

  final StudentAffairsClient client;
  final Random _random;

  static const int pageSize = 10;
  static const int maxMaterialBytes = 20 * 1024 * 1024;
  static const Set<String> materialTypes = {'jpg', 'jpeg', 'png', 'gif', 'bmp'};
  static const String _studentRole = 'XS01';
  static final DateFormat timeFormat = DateFormat('yyyy-MM-dd HH:mm');

  Future<Object?> _leave(String method, String path, [Object? body]) =>
      client.send(XgApi.leave, method, path, body: body);

  Future<LeaveConfig> _loadConfig() async => LeaveConfig.fromJson(
        _map(await _leave('GET', 'leaveConfig/queryLeaveConfig')),
      );

  Future<LeaveOverview> loadOverview() async {
    await client.signIn();
    final [config, stats, page] = await Future.wait<Object?>([
      _loadConfig(),
      _leave('GET', 'leaveInfo/personal-statistics'),
      _loadPage(1),
    ]);
    final sums = _map(stats);
    final (records, total) = page! as (List<LeaveRecord>, int);
    return LeaveOverview(
      config: config! as LeaveConfig,
      records: records,
      total: total,
      times: xgInt(sums['leaveQty']),
      days: xgInt(sums['leaveDays']),
      hours: xgInt(sums['leaveHours']),
    );
  }

  Future<List<LeaveRecord>> loadMore(int page) async =>
      (await _loadPage(page)).$1;

  Future<(List<LeaveRecord>, int)> _loadPage(int page) async {
    final data = _map(
      await _leave(
        'POST',
        'leaveInfo/page',
        {'currentPage': page, 'pageSize': pageSize},
      ),
    );
    return (
      [for (final item in xgMaps(data['data'])) LeaveRecord.fromJson(item)],
      xgInt(data['totalCount']),
    );
  }

  Future<LeaveDetail> loadDetail(String id) async => LeaveDetail.fromJson(
        _map(
          await _leave(
            'POST',
            'leaveActivity/detail',
            {'isExtend': 0, 'uuid': id},
          ),
        ),
      );

  Future<void> cancel(String id) => _leave('DELETE', 'leaveInfo/remove', {
        'uuidList': [id],
      });

  /// Throws when the school does not accept a new request right now.
  Future<LeaveFormData> loadForm() async {
    final account = await client.signIn();
    final flag = xgText(
      _map(await _leave('GET', 'leaveInfo/can-apply'))['applyFlag'],
    );
    if (flag != 'ALLOWED') {
      throw XgApiException(
        flag == 'NOT_ALLOWED'
            ? appL10n.leaveNotOpen
            : appL10n.leaveUnfinishedExists,
      );
    }
    final [config, codes, areas, terms, student] = await Future.wait<Object?>([
      _loadConfig(),
      client.send(
        XgApi.hall,
        'POST',
        'biz-common/system/data-code-list/mulit',
        body: {
          'codes': ['QJYY'],
        },
      ),
      client.send(XgApi.hall, 'POST', 'biz-common/system/area-list-tree'),
      client.send(XgApi.hall, 'POST', 'biz-common/term-list'),
      _leave(
        'GET',
        'leaveInfo/get-student-info/'
        '${Uri.encodeComponent(account.studentNumber)}',
      ),
    ]);
    final term = xgMaps(terms)
        .where((term) => xgInt(term['isCurrentTerm']) == 1)
        .firstOrNull;
    if (term == null) throw XgApiException(appL10n.leaveNoTerm);
    return LeaveFormData(
      config: config! as LeaveConfig,
      types: [
        for (final type in xgMaps(_map(codes)['QJYY']))
          if (xgInt(type['isEnabled']) == 1)
            LeaveType(
              code: xgText(type['dataCode']),
              name: xgText(type['dataName']),
            ),
      ],
      areas: [for (final area in xgMaps(areas)) LeaveArea.fromJson(area)],
      term: LeaveTerm.fromJson(term),
      student: LeaveStudent.fromJson(_map(student)),
    );
  }

  /// Returns what is wrong with the times, or null.
  static String? checkTimes(
    LeaveRequest request,
    LeaveConfig config, {
    required DateTime now,
  }) {
    final l10n = appL10n;
    if (!request.endsAt.isAfter(request.beginsAt)) return l10n.leaveEndFirst;
    if (config.needsAdvance) {
      final ahead = request.beginsAt.difference(now);
      if (config.advanceHours == 0 && ahead.isNegative) {
        return l10n.leaveBeginPast;
      }
      if (config.advanceHours > 0 &&
          ahead < Duration(hours: config.advanceHours)) {
        return l10n.leaveTooLate(config.advanceHours);
      }
    }
    if (!request.outEndsAt.isAfter(request.outBeginsAt)) {
      return l10n.leaveOutEndFirst;
    }
    if (request.outBeginsAt.isBefore(request.beginsAt) ||
        request.outEndsAt.isAfter(request.endsAt)) {
      return l10n.leaveOutOutside;
    }
    return null;
  }

  /// Asks the school whether the leave is too long. Returns the reason.
  Future<String?> checkLimit(LeaveRequest request, LeaveFormData form) async {
    if (!form.config.limitsDuration) return null;
    final reply = _map(
      await _leave('POST', 'leaveInfo/duration', {
        'studentNo': form.student.number,
        'leaveBeginTime': timeFormat.format(request.beginsAt),
        'leaveEndTime': timeFormat.format(request.endsAt),
      }),
    );
    return xgInt(reply['valid']) != 0
        ? null
        : appL10n.leaveOverLimit(xgInt(reply['limit']));
  }

  /// Sends the request to the counselor. [signature] is a PNG picture.
  /// Throws [LeaveOutcomeUnknown] when no usable answer came back.
  Future<void> submit(
    LeaveRequest request,
    LeaveFormData form, {
    Uint8List? signature,
  }) async {
    var groupId = '';
    if (request.materials.isNotEmpty) {
      groupId = _newGroupId();
      for (final material in request.materials) {
        await client.upload(groupId, material.name, material.bytes);
      }
    }
    final body = _buildBody(request, form, groupId, signature);
    try {
      await _leave('POST', 'leaveInfo/apply', body);
    } catch (e) {
      if (e is TimeoutException ||
          e is XgBadReplyException ||
          isNetworkUnreachableError(e)) {
        throw const LeaveOutcomeUnknown();
      }
      rethrow;
    }
  }

  Map<String, dynamic> _buildBody(
    LeaveRequest request,
    LeaveFormData form,
    String groupId,
    Uint8List? signature,
  ) {
    final duration = request.duration;
    final path = request.destination;
    final province = path.elementAtOrNull(0);
    final city = path.elementAtOrNull(1);
    final county = path.elementAtOrNull(2);
    return {
      'handleType': _studentRole,
      'leaveInfoReqDto': {
        'uuid': '',
        'schoolTerm': form.term.code,
        'beginYear': form.term.beginYear,
        'endYear': form.term.endYear,
        'termNo': form.term.number,
        'leaveType': request.typeCode,
        'leaveTypeName': '',
        'leaveReason': request.reason,
        'leaveBeginTime': timeFormat.format(request.beginsAt),
        'leaveEndTime': timeFormat.format(request.endsAt),
        'leaveDays': duration.inDays,
        'leaveHours': duration.inHours % 24,
        'leaveMinutes': duration.inMinutes % 60,
        'isToldGuarder': request.toldGuardian ? 1 : 0,
        'guarderName': request.guardianName,
        'guarderTel': request.guardianPhone,
        'mobileNumber': request.phone,
        'isOut': 1,
        'attachmentGroupUuid': groupId,
        'flowCurrMsg': '',
        'flowCurrNodeOperateRole': _studentRole,
        'flowNextNodeOperateRole': '',
        'oldLeaveUuid': '',
        'isLeaveCity':
            form.config.isLeavingCity(form.student.campusNo, path) ? 1 : 0,
        'signatureAttachmentUuid': '',
        if (signature != null)
          'signatureAttachmentBase64':
              'data:image/png;base64,${base64Encode(signature)}',
      },
      'leaveOutInfoReqDto': {
        'uuid': '',
        'leaveUuid': '',
        'outProvince': province?.name ?? '',
        'outProvinceCode': province?.code ?? '',
        'outCity': city?.name ?? '',
        'outCityCode': city?.code ?? '',
        'outCounty': county?.name ?? '',
        'outCountyCode': county?.code ?? '',
        'outDetailAddress': request.address,
        'outLocation': path.last.fullName,
        'outLocationCode': path.last.code,
        'outAddress': '${path.last.fullName}${request.address}',
        'outLeaveTime': timeFormat.format(request.outBeginsAt),
        'outBackTime': timeFormat.format(request.outEndsAt),
        'outTrips': request.trip,
        'outContacts': request.contact,
        'outContactsRelationship': request.contactRelation,
        'outContactsTel': request.contactPhone,
      },
    };
  }

  /// A random version 4 UUID without dashes.
  String _newGroupId() {
    final bytes = [for (var i = 0; i < 16; i++) _random.nextInt(256)];
    bytes[6] = bytes[6] & 0x0f | 0x40;
    bytes[8] = bytes[8] & 0x3f | 0x80;
    return [
      for (final byte in bytes) byte.toRadixString(16).padLeft(2, '0'),
    ].join();
  }

  static Map<String, dynamic> _map(Object? data) =>
      data is Map<String, dynamic> ? data : const {};
}
