import 'exam_entry.dart';
import 'score_entry.dart';

/// Classification of a detected timetable change between two sync snapshots.
enum ScheduleChangeKind {
  added,
  removed,
  roomChanged,
  weeksChanged,
  slotOrTeacherChanged,
}

extension ScheduleChangeKindX on ScheduleChangeKind {
  String get label => switch (this) {
        ScheduleChangeKind.added => '新增课程',
        ScheduleChangeKind.removed => '删除课程',
        ScheduleChangeKind.roomChanged => '更换教室',
        ScheduleChangeKind.weeksChanged => '调整周次',
        ScheduleChangeKind.slotOrTeacherChanged => '调时段 / 教师',
      };

  String get shortTag => switch (this) {
        ScheduleChangeKind.added => '新增',
        ScheduleChangeKind.removed => '删除',
        ScheduleChangeKind.roomChanged => '换教室',
        ScheduleChangeKind.weeksChanged => '改周次',
        ScheduleChangeKind.slotOrTeacherChanged => '调时段',
      };
}

/// Single diff item comparing previous and updated academic timetable blocks.
class ScheduleChangeItem {
  const ScheduleChangeItem({
    required this.kind,
    required this.courseName,
    this.courseCode = '',
    required this.weekday,
    required this.startSection,
    required this.span,
    this.teacher = '',
    this.room = '',
    this.weeksText = '',
    this.oldRoom = '',
    this.oldWeeksText = '',
    this.oldWeekday,
    this.oldStartSection,
    this.oldSpan,
    this.oldTeacher = '',
  });

  final ScheduleChangeKind kind;
  final String courseName;
  final String courseCode;
  final int weekday;
  final int startSection;
  final int span;
  final String teacher;
  final String room;
  final String weeksText;
  final String oldRoom;
  final String oldWeeksText;
  final int? oldWeekday;
  final int? oldStartSection;
  final int? oldSpan;
  final String oldTeacher;

  static const List<String> _weekdayNames = [
    '一',
    '二',
    '三',
    '四',
    '五',
    '六',
    '日',
  ];

  static String formatSlot(int weekday, int startSection, int span) {
    final dayChar = _weekdayNames[(weekday - 1).clamp(0, 6)];
    final endSection = startSection + span - 1;
    final secText =
        span <= 1 ? '第$startSection节' : '第$startSection-$endSection节';
    return '周$dayChar $secText';
  }

  String get slotLabel => formatSlot(weekday, startSection, span);

  String get detailText {
    switch (kind) {
      case ScheduleChangeKind.added:
        final roomPart = room.isNotEmpty ? ' · $room' : '';
        final weeksPart = weeksText.isNotEmpty ? ' ($weeksText)' : '';
        return '$slotLabel$roomPart$weeksPart';
      case ScheduleChangeKind.removed:
        final roomPart = room.isNotEmpty ? ' · $room' : '';
        return '原 $slotLabel$roomPart';
      case ScheduleChangeKind.roomChanged:
        final prev = oldRoom.isNotEmpty ? oldRoom : '待定';
        final next = room.isNotEmpty ? room : '待定';
        return '$slotLabel · 教室：$prev → $next';
      case ScheduleChangeKind.weeksChanged:
        final prev = oldWeeksText.isNotEmpty ? oldWeeksText : '未注明';
        final next = weeksText.isNotEmpty ? weeksText : '未注明';
        return '$slotLabel · 周次：$prev → $next';
      case ScheduleChangeKind.slotOrTeacherChanged:
        final parts = <String>[];
        if (oldWeekday != null &&
            oldStartSection != null &&
            oldSpan != null &&
            (oldWeekday != weekday ||
                oldStartSection != startSection ||
                oldSpan != span)) {
          parts.add(
            '时间：${formatSlot(oldWeekday!, oldStartSection!, oldSpan!)} → $slotLabel',
          );
        }
        if (oldTeacher != teacher &&
            (oldTeacher.isNotEmpty || teacher.isNotEmpty)) {
          parts.add(
            '教师：${oldTeacher.isEmpty ? "待定" : oldTeacher} → ${teacher.isEmpty ? "待定" : teacher}',
          );
        }
        if (oldRoom != room && (oldRoom.isNotEmpty || room.isNotEmpty)) {
          parts.add(
            '教室：${oldRoom.isEmpty ? "待定" : oldRoom} → ${room.isEmpty ? "待定" : room}',
          );
        }
        if (parts.isEmpty) {
          parts.add(slotLabel);
        }
        return parts.join('；');
    }
  }

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        'courseName': courseName,
        'courseCode': courseCode,
        'weekday': weekday,
        'startSection': startSection,
        'span': span,
        'teacher': teacher,
        'room': room,
        'weeksText': weeksText,
        'oldRoom': oldRoom,
        'oldWeeksText': oldWeeksText,
        'oldWeekday': oldWeekday,
        'oldStartSection': oldStartSection,
        'oldSpan': oldSpan,
        'oldTeacher': oldTeacher,
      };

  factory ScheduleChangeItem.fromJson(Map<String, dynamic> json) {
    final kindName = json['kind'] as String? ?? 'added';
    final kind = ScheduleChangeKind.values.firstWhere(
      (k) => k.name == kindName,
      orElse: () => ScheduleChangeKind.added,
    );
    return ScheduleChangeItem(
      kind: kind,
      courseName: json['courseName'] as String? ?? '',
      courseCode: json['courseCode'] as String? ?? '',
      weekday: (json['weekday'] as num?)?.toInt() ?? 1,
      startSection: (json['startSection'] as num?)?.toInt() ?? 1,
      span: (json['span'] as num?)?.toInt() ?? 2,
      teacher: json['teacher'] as String? ?? '',
      room: json['room'] as String? ?? '',
      weeksText: json['weeksText'] as String? ?? '',
      oldRoom: json['oldRoom'] as String? ?? '',
      oldWeeksText: json['oldWeeksText'] as String? ?? '',
      oldWeekday: (json['oldWeekday'] as num?)?.toInt(),
      oldStartSection: (json['oldStartSection'] as num?)?.toInt(),
      oldSpan: (json['oldSpan'] as num?)?.toInt(),
      oldTeacher: json['oldTeacher'] as String? ?? '',
    );
  }
}

/// Persisted bundle of timetable, grade, and exam diffs discovered in one sync.
class SyncDiffSnapshot {
  const SyncDiffSnapshot({
    required this.id,
    required this.detectedAt,
    required this.semester,
    this.source = 'foreground',
    this.scheduleChanges = const [],
    this.newScores = const [],
    this.newExams = const [],
    this.acknowledged = false,
  });

  final String id;
  final DateTime detectedAt;
  final String semester;
  final String source;
  final List<ScheduleChangeItem> scheduleChanges;
  final List<ScoreEntry> newScores;
  final List<ExamEntry> newExams;
  final bool acknowledged;

  bool get hasScheduleChanges => scheduleChanges.isNotEmpty;
  bool get hasScoreChanges => newScores.isNotEmpty;
  bool get hasExamChanges => newExams.isNotEmpty;
  bool get hasAnyChange =>
      hasScheduleChanges || hasScoreChanges || hasExamChanges;

  String get summaryHeadline {
    final parts = <String>[];
    if (hasScheduleChanges) parts.add('课表变动 ${scheduleChanges.length} 项');
    if (hasScoreChanges) parts.add('新成绩 ${newScores.length} 门');
    if (hasExamChanges) parts.add('新排考 ${newExams.length} 场');
    return parts.isEmpty ? '暂无变动' : parts.join(' · ');
  }

  SyncDiffSnapshot copyWith({bool? acknowledged}) {
    return SyncDiffSnapshot(
      id: id,
      detectedAt: detectedAt,
      semester: semester,
      source: source,
      scheduleChanges: scheduleChanges,
      newScores: newScores,
      newExams: newExams,
      acknowledged: acknowledged ?? this.acknowledged,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'detectedAt': detectedAt.toIso8601String(),
        'semester': semester,
        'source': source,
        'scheduleChanges': scheduleChanges.map((e) => e.toJson()).toList(),
        'newScores': newScores.map((e) => e.toJson()).toList(),
        'newExams': newExams.map((e) => e.toJson()).toList(),
        'acknowledged': acknowledged,
      };

  factory SyncDiffSnapshot.fromJson(Map<String, dynamic> json) {
    final rawSchedule = json['scheduleChanges'] as List<dynamic>? ?? const [];
    final rawScores = json['newScores'] as List<dynamic>? ?? const [];
    final rawExams = json['newExams'] as List<dynamic>? ?? const [];
    return SyncDiffSnapshot(
      id: json['id'] as String? ?? '',
      detectedAt: DateTime.tryParse(json['detectedAt'] as String? ?? '') ??
          DateTime.now(),
      semester: json['semester'] as String? ?? '',
      source: json['source'] as String? ?? 'foreground',
      scheduleChanges: rawSchedule
          .whereType<Map>()
          .map((e) => ScheduleChangeItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      newScores: rawScores
          .whereType<Map>()
          .map((e) => ScoreEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      newExams: rawExams
          .whereType<Map>()
          .map((e) => ExamEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      acknowledged: json['acknowledged'] as bool? ?? false,
    );
  }
}
