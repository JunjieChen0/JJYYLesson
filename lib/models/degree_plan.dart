import 'course_block_data.dart';
import 'score_entry.dart';

/// What a course of the plan counts as. JWC's own words are kept beside it.
enum PlanKind { required, limited, elective, other }

enum PlanStatus { passed, current, failed, open }

/// One course of the student's degree plan, in JWC's words.
class PlanCourse {
  const PlanCourse({
    required this.term,
    required this.code,
    required this.name,
    required this.credits,
    this.attribute = '',
    this.nature = '',
  });

  factory PlanCourse.fromJson(Map<String, dynamic> json) => PlanCourse(
        term: json['term'] as String,
        code: json['code'] as String,
        name: json['name'] as String,
        credits: (json['credits'] as num).toDouble(),
        attribute: json['attribute'] as String,
        nature: json['nature'] as String,
      );

  final String term;
  final String code;
  final String name;
  final double credits;

  /// 课程属性: 必修, 限选, 任选 …
  final String attribute;

  /// 课程体系. Differs between years, and is empty where JWC gives none.
  final String nature;

  PlanKind get kind => switch (attribute) {
        '必修' => PlanKind.required,
        '限选' => PlanKind.limited,
        '任选' || '公选' => PlanKind.elective,
        _ => PlanKind.other,
      };

  Map<String, dynamic> toJson() => {
        'term': term,
        'code': code,
        'name': name,
        'credits': credits,
        'attribute': attribute,
        'nature': nature,
      };
}

/// The plan JWC keeps for the signed-in student, whatever the major.
class DegreePlan {
  const DegreePlan({
    required this.courses,
    this.earnedCredits,
    this.degreeGpa = '',
    this.semester = '',
  });

  factory DegreePlan.fromJson(Map<String, dynamic> json) => DegreePlan(
        courses: [
          for (final item in json['courses'] as List)
            PlanCourse.fromJson(item as Map<String, dynamic>),
        ],
        earnedCredits: (json['earnedCredits'] as num?)?.toDouble(),
        degreeGpa: json['degreeGpa'] as String,
        semester: json['semester'] as String,
      );

  final List<PlanCourse> courses;

  /// JWC's own sum of earned credits, if it could be read.
  final double? earnedCredits;

  /// JWC's GPA of the degree courses, as shown there.
  final String degreeGpa;

  /// The timetable's semester when the plan was read.
  final String semester;

  DegreePlan withSemester(String value) => DegreePlan(
        courses: courses,
        earnedCredits: earnedCredits,
        degreeGpa: degreeGpa,
        semester: value,
      );

  Map<String, dynamic> toJson() => {
        'courses': [for (final course in courses) course.toJson()],
        'earnedCredits': earnedCredits,
        'degreeGpa': degreeGpa,
        'semester': semester,
      };
}

/// Elective credits needed to graduate. JWC does not publish them, so the
/// student enters them.
class PlanGoals {
  const PlanGoals({this.general, this.major});

  factory PlanGoals.fromJson(Map<String, dynamic> json) => PlanGoals(
        general: (json['general'] as num?)?.toDouble(),
        major: (json['major'] as num?)?.toDouble(),
      );

  final double? general;
  final double? major;

  Map<String, dynamic> toJson() => {'general': general, 'major': major};
}

class PlanEntry {
  const PlanEntry(this.course, this.status);

  final PlanCourse course;
  final PlanStatus status;
}

/// Number and credits of some courses.
class PlanTally {
  const PlanTally(this.count, this.credits);

  factory PlanTally.of(Iterable<double> credits) =>
      PlanTally(credits.length, credits.fold(0, (sum, item) => sum + item));

  final int count;
  final double credits;
}

/// The plan compared with the grades and the current timetable.
class DegreeProgress {
  const DegreeProgress({required this.entries, required this.outside});

  factory DegreeProgress.of(
    DegreePlan plan, {
    required List<ScoreEntry> scores,
    required List<CourseBlockData> timetable,
  }) {
    final planCodes = {for (final course in plan.courses) _code(course.code)};
    final names = <String, int>{};
    for (final course in plan.courses) {
      names.update(_name(course.name), (n) => n + 1, ifAbsent: () => 1);
    }
    // Some courses have another number in the plan than in the grades. Their
    // name decides then, if only one course of the plan has it.
    String keyOf(String code, String name) {
      final byCode = _code(code);
      if (byCode.isNotEmpty && planCodes.contains(byCode)) return byCode;
      final byName = _name(name);
      return names[byName] == 1 || byCode.isEmpty ? byName : byCode;
    }

    final attempts = <String, List<ScoreEntry>>{};
    for (final score in scores) {
      attempts
          .putIfAbsent(keyOf(score.courseCode, score.courseName), () => [])
          .add(score);
    }
    final current = {
      for (final course in timetable)
        if (!course.isCustom) keyOf(course.courseCode, course.name),
    };

    final used = <String>{};
    final entries = [
      for (final course in plan.courses)
        () {
          final keys = {
            _code(course.code),
            if (names[_name(course.name)] == 1) _name(course.name),
          };
          used.addAll(keys);
          return PlanEntry(
            course,
            _status(
              [for (final key in keys) ...?attempts[key]],
              isCurrent: keys.any(current.contains),
            ),
          );
        }(),
    ];
    return DegreeProgress(
      entries: entries,
      outside: PlanTally.of([
        for (final MapEntry(:key, :value) in attempts.entries)
          if (!used.contains(key))
            // Taken again, a course still counts once.
            if (value.where(_isPassed).firstOrNull case final score?)
              score.credit,
      ]),
    );
  }

  final List<PlanEntry> entries;

  /// Passed courses that are not in the plan, such as general electives.
  final PlanTally outside;

  PlanTally tally(bool Function(PlanEntry entry) test) =>
      PlanTally.of([for (final e in entries) if (test(e)) e.course.credits]);

  PlanTally ofKind(PlanKind kind, [PlanStatus? status]) => tally(
        (e) => e.course.kind == kind && (status == null || e.status == status),
      );

  double get earnedCredits =>
      tally((e) => e.status == PlanStatus.passed).credits + outside.credits;

  double get generalElectives =>
      outside.credits + _passedElectives(isGeneral: true);

  double get majorElectives => _passedElectives(isGeneral: false);

  double _passedElectives({required bool isGeneral}) => tally(
        (e) =>
            e.course.kind == PlanKind.elective &&
            e.status == PlanStatus.passed &&
            e.course.nature.contains('通识') == isGeneral,
      ).credits;

  static PlanStatus _status(
    List<ScoreEntry> attempts, {
    required bool isCurrent,
  }) {
    if (attempts.any(_isPassed)) return PlanStatus.passed;
    if (isCurrent || attempts.any((s) => s.isDeferred || s.isAwaitingEvaluation)) {
      return PlanStatus.current;
    }
    return attempts.isEmpty ? PlanStatus.open : PlanStatus.failed;
  }

  static bool _isPassed(ScoreEntry score) =>
      score.isPassed && !score.isAwaitingEvaluation;

  static String _code(String code) => code.trim().toUpperCase();

  static String _name(String name) => name
      .replaceAll(RegExp(r'\s'), '')
      .replaceAll('（', '(')
      .replaceAll('）', ')')
      .toUpperCase();
}
