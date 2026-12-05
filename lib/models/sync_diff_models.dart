import 'exam_entry.dart';
import 'score_entry.dart';
import '../l10n/l10n.dart';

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
        ScheduleChangeKind.added => appL10n.diffKindAdded,
        ScheduleChangeKind.removed => appL10n.diffKindRemoved,
        ScheduleChangeKind.roomChanged => appL10n.diffKindRoom,
        ScheduleChangeKind.weeksChanged => appL10n.diffKindWeeks,
        ScheduleChangeKind.slotOrTeacherChanged => appL10n.diffKindSlot,
      };

  String get shortTag => switch (this) {
        ScheduleChangeKind.added => appL10n.diffTagAdded,
        ScheduleChangeKind.removed => appL10n.diffTagRemoved,
        ScheduleChangeKind.roomChanged => appL10n.diffTagRoom,
        ScheduleChangeKind.weeksChanged => appL10n.diffTagWeeks,
        ScheduleChangeKind.slotOrTeacherChanged => appL10n.diffTagSlot,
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

  static String formatSlot(int weekday, int startSection, int span) {
    final day = appL10n.weekdayShort(weekday.clamp(1, 7));
    final endSection = startSection + span - 1;
    return span <= 1
        ? appL10n.diffSlotSingle(day, startSection)
        : appL10n.diffSlotRange(day, startSection, endSection);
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
        return appL10n.diffRemovedDetail('$slotLabel$roomPart');
      case ScheduleChangeKind.roomChanged:
        final prev = oldRoom.isNotEmpty ? oldRoom : appL10n.diffTbd;
        final next = room.isNotEmpty ? room : appL10n.diffTbd;
        return '$slotLabel · ${appL10n.diffRoomChange(prev, next)}';
      case ScheduleChangeKind.weeksChanged:
        final prev =
            oldWeeksText.isNotEmpty ? oldWeeksText : appL10n.diffUnspecified;
        final next = weeksText.isNotEmpty ? weeksText : appL10n.diffUnspecified;
        return '$slotLabel · ${appL10n.diffWeeksChange(prev, next)}';
      case ScheduleChangeKind.slotOrTeacherChanged:
        final parts = <String>[];
        if (oldWeekday != null &&
            oldStartSection != null &&
            oldSpan != null &&
            (oldWeekday != weekday ||
                oldStartSection != startSection ||
                oldSpan != span)) {
          parts.add(
            appL10n.diffTimeChange(
              formatSlot(oldWeekday!, oldStartSection!, oldSpan!),
              slotLabel,
            ),
          );
        }
        if (oldTeacher != teacher &&
            (oldTeacher.isNotEmpty || teacher.isNotEmpty)) {
          parts.add(
            appL10n.diffTeacherChange(
              oldTeacher.isEmpty ? appL10n.diffTbd : oldTeacher,
              teacher.isEmpty ? appL10n.diffTbd : teacher,
            ),
          );
        }
        if (oldRoom != room && (oldRoom.isNotEmpty || room.isNotEmpty)) {
          parts.add(
            appL10n.diffRoomChange(
              oldRoom.isEmpty ? appL10n.diffTbd : oldRoom,
              room.isEmpty ? appL10n.diffTbd : room,
            ),
          );
        }
        if (parts.isEmpty) {
          parts.add(slotLabel);
        }
        return parts.join(appL10n.loginVmSeparator);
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
    if (hasScheduleChanges) parts.add(appL10n.diffSummarySchedule(scheduleChanges.length));
    if (hasScoreChanges) parts.add(appL10n.diffSummaryScores(newScores.length));
    if (hasExamChanges) parts.add(appL10n.diffSummaryExams(newExams.length));
    return parts.isEmpty ? appL10n.diffSummaryNone : parts.join(' · ');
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
