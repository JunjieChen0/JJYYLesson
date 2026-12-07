import '../data/schedule_time_format.dart';
import '../l10n/l10n.dart';

/// Represents a scheduled examination record (synced or user-created).
class ExamEntry {
  const ExamEntry({
    required this.id,
    required this.courseName,
    required this.startDateTime,
    required this.endDateTime,
    this.courseCode = '',
    this.room = '',
    this.seat = '',
    this.campus = '',
    this.examType = '期末考试',
    this.timeText = '',
    this.isCustom = false,
    this.note = '',
  });

  final String id;
  final String courseName;
  final String courseCode;
  final DateTime? startDateTime;
  final DateTime? endDateTime;
  final String room;
  final String seat;
  final String campus;
  final String examType;
  final String timeText;
  final bool isCustom;
  final String note;

  bool isFinishedAt(DateTime now) {
    final end = endDateTime ?? startDateTime;
    if (end == null) return false;
    return ScheduleTimeFormat.beijingToUtc(end)
        .isBefore(ScheduleTimeFormat.beijingToUtc(now));
  }

  /// Filters out exams that have already finished at [now] (defaults to Beijing
  /// time). Entries without a known date/time are kept.
  static List<ExamEntry> removeFinished(
    Iterable<ExamEntry> entries, {
    DateTime? now,
  }) {
    final clock = now ?? ScheduleTimeFormat.nowBeijing();
    return entries.where((e) => !e.isFinishedAt(clock)).toList();
  }

  bool isOngoingAt(DateTime now) {
    final start = startDateTime;
    final end = endDateTime;
    if (start == null || end == null) return false;
    final nowUtc = ScheduleTimeFormat.beijingToUtc(now);
    final startUtc = ScheduleTimeFormat.beijingToUtc(start);
    final endUtc = ScheduleTimeFormat.beijingToUtc(end);
    return !nowUtc.isBefore(startUtc) && !nowUtc.isAfter(endUtc);
  }

  int? daysUntil(DateTime now) {
    final start = startDateTime;
    if (start == null) return null;
    final today = DateTime.utc(now.year, now.month, now.day);
    final examDay = DateTime.utc(start.year, start.month, start.day);
    return examDay.difference(today).inDays;
  }

  String countdownLabel(DateTime now) {
    if (isOngoingAt(now)) return appL10n.examCountdownOngoing;
    if (isFinishedAt(now)) return appL10n.examCountdownFinished;
    final days = daysUntil(now);
    if (days == null) return appL10n.examCountdownTbd;
    if (days == 0) return appL10n.examCountdownToday;
    if (days == 1) return appL10n.examCountdownTomorrow;
    return appL10n.examCountdownDays(days);
  }

  String get clockRangeText {
    final start = startDateTime;
    if (start == null) return timeText;
    String hm(DateTime dt) =>
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    final end = endDateTime;
    return end != null ? '${hm(start)}-${hm(end)}' : hm(start);
  }

  String get roomAndSeatText {
    final roomPart = room.isNotEmpty ? room : appL10n.examRoomTbd;
    return seat.isNotEmpty ? appL10n.examRoomSeat(roomPart, seat) : roomPart;
  }

  ExamEntry copyWith({
    String? id,
    String? courseName,
    String? courseCode,
    DateTime? startDateTime,
    DateTime? endDateTime,
    String? room,
    String? seat,
    String? campus,
    String? examType,
    String? timeText,
    bool? isCustom,
    String? note,
  }) {
    return ExamEntry(
      id: id ?? this.id,
      courseName: courseName ?? this.courseName,
      courseCode: courseCode ?? this.courseCode,
      startDateTime: startDateTime ?? this.startDateTime,
      endDateTime: endDateTime ?? this.endDateTime,
      room: room ?? this.room,
      seat: seat ?? this.seat,
      campus: campus ?? this.campus,
      examType: examType ?? this.examType,
      timeText: timeText ?? this.timeText,
      isCustom: isCustom ?? this.isCustom,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'courseName': courseName,
        'courseCode': courseCode,
        'startDateTime': startDateTime == null
            ? null
            : ScheduleTimeFormat.formatBeijingIso(startDateTime!),
        'endDateTime': endDateTime == null
            ? null
            : ScheduleTimeFormat.formatBeijingIso(endDateTime!),
        'room': room,
        'seat': seat,
        'campus': campus,
        'examType': examType,
        'timeText': timeText,
        'isCustom': isCustom,
        'note': note,
      };

  factory ExamEntry.fromJson(Map<String, dynamic> json) {
    return ExamEntry(
      id: (json['id'] as String?) ?? '',
      courseName: (json['courseName'] as String?) ?? '',
      courseCode: (json['courseCode'] as String?) ?? '',
      startDateTime: json['startDateTime'] != null
          ? ScheduleTimeFormat.parseBeijingWallClock(
              json['startDateTime'].toString(),
            )
          : null,
      endDateTime: json['endDateTime'] != null
          ? ScheduleTimeFormat.parseBeijingWallClock(
              json['endDateTime'].toString(),
            )
          : null,
      room: (json['room'] as String?) ?? '',
      seat: (json['seat'] as String?) ?? '',
      campus: (json['campus'] as String?) ?? '',
      examType: (json['examType'] as String?) ?? '期末考试',
      timeText: (json['timeText'] as String?) ?? '',
      isCustom: (json['isCustom'] as bool?) ?? false,
      note: (json['note'] as String?) ?? '',
    );
  }
}
