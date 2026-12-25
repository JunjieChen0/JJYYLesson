import 'dart:convert';

import 'student_affairs_models.dart';

/// The school's rules for asking for leave.
class LeaveConfig {
  const LeaveConfig({
    this.noticeHtml = '',
    this.noticeSeconds = 0,
    this.needsNotice = false,
    this.promiseHtml = '',
    this.needsPromise = false,
    this.needsSignature = false,
    this.needsAdvance = false,
    this.advanceHours = 0,
    this.limitsDuration = false,
    this.recognizesCity = false,
    this.cityAreas = const {},
    this.materialHint = '',
    this.allowsRenewal = false,
    this.allowsReportBack = false,
    this.issuesProof = false,
  });

  factory LeaveConfig.fromJson(Map<String, dynamic> json) {
    final reportBack = json['removeLeave'];
    return LeaveConfig(
      noticeHtml: xgText(json['leaveNotice']),
      noticeSeconds: xgInt(json['readNoticeTime']),
      needsNotice: xgInt(json['needLeaveNotice']) != 0,
      promiseHtml: xgText(json['leavePromise']),
      needsPromise: xgInt(json['needLeavePromise']) != 0,
      needsSignature: xgInt(json['needSign']) != 0,
      needsAdvance: xgInt(json['needAdvanced']) != 0,
      advanceHours: xgInt(json['needAdvanceHours']),
      limitsDuration: xgInt(json['needLimitTime']) != 0,
      recognizesCity: xgInt(json['needRecognition']) != 0,
      cityAreas: {
        for (final campus in xgMaps(json['recognition']))
          xgText(campus['campusNo']): _areas(campus['address']),
      },
      materialHint: xgText(json['leaveMaterial']),
      allowsRenewal: xgInt(json['needRenewal']) != 0,
      allowsReportBack: reportBack is List &&
          (reportBack.contains('APPLY') || reportBack.contains('LOCATION')),
      issuesProof: xgInt(json['needConfirmation']) != 0,
    );
  }

  final String noticeHtml;
  final int noticeSeconds;
  final bool needsNotice;
  final String promiseHtml;
  final bool needsPromise;
  final bool needsSignature;
  final bool needsAdvance;
  final int advanceHours;
  final bool limitsDuration;
  final bool recognizesCity;

  /// Per campus, the areas that count as inside the city. Null when the
  /// school has not set any for that campus.
  final Map<String, List<Map<String, dynamic>>?> cityAreas;
  final String materialHint;
  final bool allowsRenewal;
  final bool allowsReportBack;
  final bool issuesProof;

  static List<Map<String, dynamic>>? _areas(Object? raw) {
    final text = xgText(raw);
    if (text.isEmpty) return null;
    return xgMaps(jsonDecode(text));
  }

  /// Whether the destination counts as leaving the city, worked out the way
  /// the school's own form does.
  bool isLeavingCity(String campusNo, List<LeaveArea> path) {
    if (!recognizesCity) return false;
    if (cityAreas.containsKey(campusNo)) {
      final areas = cityAreas[campusNo];
      return areas != null && !_contains(areas, path);
    }
    if (campusNo.isNotEmpty) return false;
    return cityAreas.values.any((areas) => !_contains(areas ?? const [], path));
  }

  static bool _contains(
    List<Map<String, dynamic>> areas,
    List<LeaveArea> path,
  ) {
    const levels = ['provinceCode', 'cityCode', 'regionCode'];
    if (path.isEmpty) return false;
    final key = levels[path.length - 1];
    return areas.any((area) => xgText(area[key]) == path.last.code);
  }
}

class LeaveType {
  const LeaveType({required this.code, required this.name});

  final String code;
  final String name;
}

/// A province, city or county.
class LeaveArea {
  const LeaveArea({
    required this.code,
    required this.name,
    required this.fullName,
    this.children = const [],
  });

  factory LeaveArea.fromJson(Map<String, dynamic> json) {
    final name = xgText(json['areaName']);
    final fullName = xgText(json['showName']);
    return LeaveArea(
      code: xgText(json['areaCode']),
      name: name,
      fullName: fullName.isEmpty ? name : fullName,
      children: [
        for (final child in xgMaps(json['children'])) LeaveArea.fromJson(child),
      ],
    );
  }

  final String code;
  final String name;
  final String fullName;
  final List<LeaveArea> children;
}

class LeaveTerm {
  const LeaveTerm({
    required this.code,
    required this.name,
    required this.beginYear,
    required this.endYear,
    required this.number,
  });

  factory LeaveTerm.fromJson(Map<String, dynamic> json) => LeaveTerm(
        code: xgText(json['schoolTerm']),
        name: xgText(json['schoolTermName']),
        beginYear: xgInt(json['beginYear']),
        endYear: xgInt(json['endYear']),
        number: xgInt(json['termNo']),
      );

  final String code;
  final String name;
  final int beginYear;
  final int endYear;
  final int number;
}

class LeaveStudent {
  const LeaveStudent({
    required this.number,
    required this.name,
    required this.campusNo,
    required this.phone,
    required this.guardianName,
    required this.guardianPhone,
  });

  factory LeaveStudent.fromJson(Map<String, dynamic> json) => LeaveStudent(
        number: xgText(json['studentNo']),
        name: xgText(json['studentName']),
        campusNo: xgText(json['campusNo']),
        phone: xgText(json['mobilePhone']),
        guardianName: xgText(json['guarderName']),
        guardianPhone: xgText(json['guarderTel']),
      );

  final String number;
  final String name;
  final String campusNo;
  final String phone;
  final String guardianName;
  final String guardianPhone;
}

/// What the form needs before it can be filled in.
class LeaveFormData {
  const LeaveFormData({
    required this.config,
    required this.types,
    required this.areas,
    required this.term,
    required this.student,
  });

  final LeaveConfig config;
  final List<LeaveType> types;
  final List<LeaveArea> areas;
  final LeaveTerm term;
  final LeaveStudent student;
}

enum LeaveState { waiting, approved, returned, refused, other }

class LeaveRecord {
  const LeaveRecord({
    required this.id,
    required this.typeName,
    required this.reason,
    required this.beginsAt,
    required this.endsAt,
    required this.days,
    required this.hours,
    required this.minutes,
    required this.place,
    required this.isOut,
    required this.status,
    required this.isRenewal,
    required this.canCancel,
    required this.canEdit,
    required this.canRenew,
    required this.canReportBack,
    required this.hasProof,
  });

  factory LeaveRecord.fromJson(Map<String, dynamic> json) {
    final asksToReportBack = json['isReportBack'] == 0 &&
        xgInt(json['isApplyReportBack']) == 1;
    return LeaveRecord(
      id: xgText(json['uuid']),
      typeName: xgText(json['leaveTypeName']),
      reason: xgText(json['leaveReason']),
      beginsAt: xgText(json['leaveBeginTime']),
      endsAt: xgText(json['leaveEndTime']),
      days: xgInt(json['leaveDays']),
      hours: xgInt(json['leaveHours']),
      minutes: xgInt(json['leaveMinutes']),
      place: xgText(json['outAddress']),
      isOut: xgInt(json['isOut']) != 0,
      status: asksToReportBack ? '申请销假' : xgText(json['flowCurrMsg']),
      isRenewal: xgText(json['oldLeaveUuid']).isNotEmpty,
      canCancel: xgInt(json['canCancel']) != 0,
      canEdit: json['flowCurrNodeOperateRole'] == 'XS01' ||
          json['flowNextNodeOperateRole'] == 'XS01',
      canRenew: xgInt(json['canExtend']) != 0,
      canReportBack: xgInt(json['canReport']) != 0,
      hasProof: xgInt(json['flowOverallState']) == 7,
    );
  }

  final String id;
  final String typeName;
  final String reason;
  final String beginsAt;
  final String endsAt;
  final int days;
  final int hours;
  final int minutes;
  final String place;
  final bool isOut;

  /// The school's own wording, such as “等待辅导员审批”.
  final String status;
  final bool isRenewal;
  final bool canCancel;
  final bool canEdit;
  final bool canRenew;
  final bool canReportBack;
  final bool hasProof;

  LeaveState get state {
    if (status.contains('拒绝') || status.contains('未通过')) {
      return LeaveState.refused;
    }
    if (status.contains('打回')) return LeaveState.returned;
    if (status.contains('等待')) return LeaveState.waiting;
    if (status.contains('通过')) return LeaveState.approved;
    return status.contains('销假') ? LeaveState.waiting : LeaveState.other;
  }
}

class LeaveOverview {
  const LeaveOverview({
    required this.config,
    required this.records,
    required this.total,
    required this.times,
    required this.days,
    required this.hours,
  });

  final LeaveConfig config;
  final List<LeaveRecord> records;
  final int total;
  final int times;
  final int days;
  final int hours;
}

class LeaveStep {
  const LeaveStep({
    required this.name,
    required this.person,
    required this.time,
    required this.comment,
    required this.status,
  });

  factory LeaveStep.fromJson(Map<String, dynamic> json) => LeaveStep(
        name: xgText(json['wftypename']),
        person: xgText(json['handleperson']),
        time: xgText(json['handletime']),
        comment: xgText(json['opinioninfo']),
        status: xgInt(json['stepstatus']),
      );

  final String name;
  final String person;
  final String time;
  final String comment;

  /// 1 sent, 3 approved, 5 returned, 7 refused, 9 sent again.
  final int status;
}

class LeaveDetail {
  const LeaveDetail({
    required this.phone,
    required this.guardianName,
    required this.guardianPhone,
    required this.toldGuardian,
    required this.outBeginsAt,
    required this.outEndsAt,
    required this.trip,
    required this.contact,
    required this.contactRelation,
    required this.contactPhone,
    required this.steps,
  });

  factory LeaveDetail.fromJson(Map<String, dynamic> json) {
    final info = json['leaveInfoRespDto'] as Map<String, dynamic>? ?? const {};
    final out =
        json['leaveOutInfoRespDto'] as Map<String, dynamic>? ?? const {};
    return LeaveDetail(
      phone: xgText(info['mobileNumber']),
      guardianName: xgText(info['guarderName']),
      guardianPhone: xgText(info['guarderTel']),
      toldGuardian: xgInt(info['isToldGuarder']) == 1,
      outBeginsAt: xgText(out['outLeaveTime']),
      outEndsAt: xgText(out['outBackTime']),
      trip: xgText(out['outTrips']),
      contact: xgText(out['outContacts']),
      contactRelation: xgText(out['outContactsRelationship']),
      contactPhone: xgText(out['outContactsTel']),
      steps: [
        for (final step in xgMaps(json['applyFormStepInfoList']))
          LeaveStep.fromJson(step),
      ],
    );
  }

  final String phone;
  final String guardianName;
  final String guardianPhone;
  final bool toldGuardian;
  final String outBeginsAt;
  final String outEndsAt;
  final String trip;
  final String contact;
  final String contactRelation;
  final String contactPhone;
  final List<LeaveStep> steps;
}

/// A picture that proves the reason, still on the phone.
class LeaveMaterial {
  const LeaveMaterial({required this.name, required this.bytes});

  final String name;
  final List<int> bytes;
}

/// A filled-in form.
class LeaveRequest {
  const LeaveRequest({
    required this.phone,
    required this.typeCode,
    required this.beginsAt,
    required this.endsAt,
    required this.reason,
    required this.guardianName,
    required this.guardianPhone,
    required this.toldGuardian,
    required this.destination,
    required this.address,
    required this.outBeginsAt,
    required this.outEndsAt,
    required this.trip,
    required this.contact,
    required this.contactRelation,
    required this.contactPhone,
    this.materials = const [],
  });

  final String phone;
  final String typeCode;
  final DateTime beginsAt;
  final DateTime endsAt;
  final String reason;
  final String guardianName;
  final String guardianPhone;
  final bool toldGuardian;

  /// Province, city and county, as far down as the school lists them.
  final List<LeaveArea> destination;
  final String address;
  final DateTime outBeginsAt;
  final DateTime outEndsAt;
  final String trip;
  final String contact;
  final String contactRelation;
  final String contactPhone;
  final List<LeaveMaterial> materials;

  Duration get duration => endsAt.difference(beginsAt);
}
