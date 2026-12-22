/// Standard used to convert NJUST non-numeric level grades into equivalent percentage scores.
enum LevelScoreStandard {
  /// Official NJUST 10-level / 5-level equivalence (`优=90, 优-=87, ..., 及格=60`).
  njustTenLevel,

  /// Traditional 5-level midpoint equivalence (`优=95, 良=85, 中=75, 及格=65`),
  /// preserving sub-levels (`优-=87, 良+=83, ...`).
  fiveLevelMidpoint,
}

extension LevelScoreStandardX on LevelScoreStandard {
  String get storageKey => switch (this) {
        LevelScoreStandard.njustTenLevel => 'ten_level',
        LevelScoreStandard.fiveLevelMidpoint => 'five_midpoint',
      };

  String get label => switch (this) {
        LevelScoreStandard.njustTenLevel => '南理工十级制 (优90/良80)',
        LevelScoreStandard.fiveLevelMidpoint => '五级制中位分 (优95/良85)',
      };

  String get shortLabel => switch (this) {
        LevelScoreStandard.njustTenLevel => '十级制口径 (优90/良80/中70/及格60)',
        LevelScoreStandard.fiveLevelMidpoint => '五级中位口径 (优95/良85/中75/及格65)',
      };

  static LevelScoreStandard fromStorageKey(String? key) {
    return switch (key) {
      'five_midpoint' => LevelScoreStandard.fiveLevelMidpoint,
      _ => LevelScoreStandard.njustTenLevel,
    };
  }
}

/// A single row in the official NJUST grade-to-score-to-GPA reference table.
class NjustGradeScaleRow {
  const NjustGradeScaleRow({
    required this.gradeLabel,
    required this.letterLabel,
    required this.scoreRange,
    required this.gpa4,
    required this.tenLevelScore,
    required this.fiveLevelScore,
  });

  final String gradeLabel;
  final String letterLabel;
  final String scoreRange;
  final double gpa4;
  final double tenLevelScore;
  final double fiveLevelScore;

  double scoreFor(LevelScoreStandard standard) => switch (standard) {
        LevelScoreStandard.njustTenLevel => tenLevelScore,
        LevelScoreStandard.fiveLevelMidpoint => fiveLevelScore,
      };
}

/// Represents an academic grade record and supports GPA simulation.
class ScoreEntry {
  const ScoreEntry({
    required this.id,
    required this.semester,
    required this.courseName,
    required this.scoreText,
    required this.credit,
    this.courseCode = '',
    this.gpa,
    this.courseAttribute = '',
    this.courseNature = '',
    this.examType = '',
    this.isSimulated = false,
    this.included = true,
  });

  final String id;
  final String semester;
  final String courseCode;
  final String courseName;
  final String scoreText;
  final double credit;
  final double? gpa;
  final String courseAttribute;
  final String courseNature;
  final String examType;
  final bool isSimulated;
  final bool included;

  double? get numericScore => numericScoreWith(LevelScoreStandard.njustTenLevel);

  double? numericScoreWith(LevelScoreStandard standard) =>
      GpaCalculator.parseNumericScore(scoreText, standard: standard);

  double? get effectiveGpa => gpa != null
      ? gpa!.clamp(0.0, 4.0)
      : GpaCalculator.gpa4FromScoreText(scoreText);

  bool get isDeferred => GpaCalculator.isDeferred(scoreText);

  /// JWC shows `请评教` instead of the grade until the course is evaluated.
  bool get isAwaitingEvaluation => scoreText.contains('评教');

  bool get isPassed {
    if (isDeferred) return false;
    if (GpaCalculator.isTwoLevelPass(scoreText)) return true;
    if (GpaCalculator.isFailureGrade(scoreText)) return false;
    final numScore = numericScore;
    if (numScore != null) return numScore >= 60;
    return scoreText.trim().isNotEmpty;
  }

  bool get isFailed {
    if (isDeferred) return false;
    if (GpaCalculator.isFailureGrade(scoreText)) return true;
    final numScore = numericScore;
    if (numScore != null) return numScore < 60;
    return false;
  }

  ScoreEntry copyWith({
    String? id,
    String? semester,
    String? courseCode,
    String? courseName,
    String? scoreText,
    double? credit,
    double? gpa,
    bool clearGpa = false,
    String? courseAttribute,
    String? courseNature,
    String? examType,
    bool? isSimulated,
    bool? included,
  }) {
    return ScoreEntry(
      id: id ?? this.id,
      semester: semester ?? this.semester,
      courseCode: courseCode ?? this.courseCode,
      courseName: courseName ?? this.courseName,
      scoreText: scoreText ?? this.scoreText,
      credit: credit ?? this.credit,
      gpa: clearGpa ? null : (gpa ?? this.gpa),
      courseAttribute: courseAttribute ?? this.courseAttribute,
      courseNature: courseNature ?? this.courseNature,
      examType: examType ?? this.examType,
      isSimulated: isSimulated ?? this.isSimulated,
      included: included ?? this.included,
    );
  }

  /// Identity of a transcript row that stays stable across syncs (the jwc row
  /// index inside [id] shifts whenever new grades are inserted above it).
  String get syncKey =>
      '${semester.trim()}|${courseCode.trim()}|${courseName.trim()}|${examType.trim()}';

  /// Carries the user's "exclude from GPA" choices from [previous] onto freshly
  /// synced [next] rows, so a refresh never silently resets them.
  static List<ScoreEntry> carryOverInclusion(
    List<ScoreEntry> previous,
    List<ScoreEntry> next,
  ) {
    final excluded = {
      for (final s in previous)
        if (!s.included) s.syncKey,
    };
    if (excluded.isEmpty) return List.of(next);
    return [
      for (final s in next)
        excluded.contains(s.syncKey) ? s.copyWith(included: false) : s,
    ];
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'semester': semester,
        'courseCode': courseCode,
        'courseName': courseName,
        'scoreText': scoreText,
        'credit': credit,
        'gpa': gpa,
        'courseAttribute': courseAttribute,
        'courseNature': courseNature,
        'examType': examType,
        'isSimulated': isSimulated,
        'included': included,
      };

  factory ScoreEntry.fromJson(Map<String, dynamic> json) {
    return ScoreEntry(
      id: (json['id'] as String?) ?? '',
      semester: (json['semester'] as String?) ?? '',
      courseCode: (json['courseCode'] as String?) ?? '',
      courseName: (json['courseName'] as String?) ?? '',
      scoreText: (json['scoreText'] as String?) ?? '',
      credit: ((json['credit'] as num?) ?? 0).toDouble(),
      gpa: (json['gpa'] as num?)?.toDouble(),
      courseAttribute: (json['courseAttribute'] as String?) ?? '',
      courseNature: (json['courseNature'] as String?) ?? '',
      examType: (json['examType'] as String?) ?? '',
      isSimulated: (json['isSimulated'] as bool?) ?? false,
      included: (json['included'] as bool?) ?? true,
    );
  }
}

class GpaSummary {
  const GpaSummary({
    required this.gpa5Scale,
    required this.gpa4Scale,
    required this.weightedAverage,
    required this.totalCredits,
    required this.passedCredits,
    required this.courseCount,
    this.passedCount = 0,
    this.failedCount = 0,
    this.gpaCredits = 0,
    this.scoreCredits = 0,
  });

  final double gpa5Scale;
  final double gpa4Scale;
  final double weightedAverage;
  final double totalCredits;
  final double passedCredits;
  final int courseCount;
  final int passedCount;
  final int failedCount;
  final double gpaCredits;
  final double scoreCredits;

  static const GpaSummary empty = GpaSummary(
    gpa5Scale: 0,
    gpa4Scale: 0,
    weightedAverage: 0,
    totalCredits: 0,
    passedCredits: 0,
    courseCount: 0,
    passedCount: 0,
    failedCount: 0,
    gpaCredits: 0,
    scoreCredits: 0,
  );
}

class GpaCalculator {
  const GpaCalculator._();

  /// Official NJUST 10-level / 5-level / letter grade conversion table.
  static const List<NjustGradeScaleRow> gradeScaleRows = [
    NjustGradeScaleRow(
      gradeLabel: '优 / 优秀',
      letterLabel: 'A',
      scoreRange: '90 ~ 100',
      gpa4: 4.0,
      tenLevelScore: 90,
      fiveLevelScore: 95,
    ),
    NjustGradeScaleRow(
      gradeLabel: '优-',
      letterLabel: 'A-',
      scoreRange: '85 ~ 89.5',
      gpa4: 3.7,
      tenLevelScore: 87,
      fiveLevelScore: 87,
    ),
    NjustGradeScaleRow(
      gradeLabel: '良+',
      letterLabel: 'B+',
      scoreRange: '82 ~ 84.5',
      gpa4: 3.3,
      tenLevelScore: 83,
      fiveLevelScore: 83,
    ),
    NjustGradeScaleRow(
      gradeLabel: '良 / 良好',
      letterLabel: 'B',
      scoreRange: '78 ~ 81.5',
      gpa4: 3.0,
      tenLevelScore: 80,
      fiveLevelScore: 85,
    ),
    NjustGradeScaleRow(
      gradeLabel: '良-',
      letterLabel: 'B-',
      scoreRange: '75 ~ 77.5',
      gpa4: 2.7,
      tenLevelScore: 76,
      fiveLevelScore: 76,
    ),
    NjustGradeScaleRow(
      gradeLabel: '中+',
      letterLabel: 'C+',
      scoreRange: '72 ~ 74.5',
      gpa4: 2.3,
      tenLevelScore: 73,
      fiveLevelScore: 73,
    ),
    NjustGradeScaleRow(
      gradeLabel: '中 / 中等',
      letterLabel: 'C',
      scoreRange: '68 ~ 71.5',
      gpa4: 2.0,
      tenLevelScore: 70,
      fiveLevelScore: 75,
    ),
    NjustGradeScaleRow(
      gradeLabel: '中-',
      letterLabel: 'C-',
      scoreRange: '64 ~ 67.5',
      gpa4: 1.5,
      tenLevelScore: 66,
      fiveLevelScore: 66,
    ),
    NjustGradeScaleRow(
      gradeLabel: '及格',
      letterLabel: 'D',
      scoreRange: '60 ~ 63.5',
      gpa4: 1.0,
      tenLevelScore: 60,
      fiveLevelScore: 65,
    ),
    NjustGradeScaleRow(
      gradeLabel: '不及格',
      letterLabel: 'F',
      scoreRange: '< 60',
      gpa4: 0.0,
      tenLevelScore: 0,
      fiveLevelScore: 0,
    ),
  ];

  static const Set<String> _twoLevelPassGrades = {
    '通过',
    '合格',
    '免修',
    'P',
    'PASS',
  };

  static const Set<String> _deferredGrades = {
    '缓考',
  };

  static const Set<String> _failureGrades = {
    '不及格',
    '不合格',
    '未通过',
    '不通过',
    '缺考',
    '违纪',
    '作弊',
    '取消资格',
    'F',
    'FAIL',
  };

  static const Map<String, double> _tenLevelScoreMap = {
    '优秀': 90,
    '优': 90,
    'A': 90,
    '优-': 87,
    'A-': 87,
    '良+': 83,
    'B+': 83,
    '良好': 80,
    '良': 80,
    'B': 80,
    '良-': 76,
    'B-': 76,
    '中+': 73,
    'C+': 73,
    '中等': 70,
    '中': 70,
    'C': 70,
    '中-': 66,
    'C-': 66,
    '及格': 60,
    'D': 60,
    '不及格': 0,
    '不合格': 0,
    '未通过': 0,
    '不通过': 0,
    '缺考': 0,
    '违纪': 0,
    '作弊': 0,
    '取消资格': 0,
    'F': 0,
    'FAIL': 0,
  };

  static const Map<String, double> _fiveLevelMidpointScoreMap = {
    '优秀': 95,
    '优': 95,
    'A': 95,
    '优-': 87,
    'A-': 87,
    '良+': 83,
    'B+': 83,
    '良好': 85,
    '良': 85,
    'B': 85,
    '良-': 76,
    'B-': 76,
    '中+': 73,
    'C+': 73,
    '中等': 75,
    '中': 75,
    'C': 75,
    '中-': 66,
    'C-': 66,
    '及格': 65,
    'D': 65,
    '不及格': 0,
    '不合格': 0,
    '未通过': 0,
    '不通过': 0,
    '缺考': 0,
    '违纪': 0,
    '作弊': 0,
    '取消资格': 0,
    'F': 0,
    'FAIL': 0,
  };

  static const Map<String, double> _levelGpa4Map = {
    '优秀': 4.0,
    '优': 4.0,
    'A': 4.0,
    '优-': 3.7,
    'A-': 3.7,
    '良+': 3.3,
    'B+': 3.3,
    '良好': 3.0,
    '良': 3.0,
    'B': 3.0,
    '良-': 2.7,
    'B-': 2.7,
    '中+': 2.3,
    'C+': 2.3,
    '中等': 2.0,
    '中': 2.0,
    'C': 2.0,
    '中-': 1.5,
    'C-': 1.5,
    '及格': 1.0,
    'D': 1.0,
    '不及格': 0.0,
    '不合格': 0.0,
    '未通过': 0.0,
    '不通过': 0.0,
    '缺考': 0.0,
    '违纪': 0.0,
    '作弊': 0.0,
    '取消资格': 0.0,
    'F': 0.0,
    'FAIL': 0.0,
  };

  static String _normalizeGrade(String raw) {
    return raw
        .trim()
        .replaceAll(RegExp(r'\s+'), '')
        .replaceAll('－', '-')
        .replaceAll('—', '-')
        .replaceAll('–', '-')
        .replaceAll('＋', '+');
  }

  static bool isRawNumeric(String raw) => double.tryParse(raw.trim()) != null;

  static bool isTwoLevelPass(String raw) {
    final norm = _normalizeGrade(raw).toUpperCase();
    return _twoLevelPassGrades.contains(norm);
  }

  static bool isDeferred(String raw) =>
      _deferredGrades.contains(_normalizeGrade(raw));

  static bool isFailureGrade(String raw) {
    final norm = _normalizeGrade(raw).toUpperCase();
    return _failureGrades.contains(norm);
  }

  static double? parseNumericScore(
    String raw, {
    LevelScoreStandard standard = LevelScoreStandard.njustTenLevel,
  }) {
    final trimmed = raw.trim();
    final direct = double.tryParse(trimmed);
    if (direct != null) return direct;

    final norm = _normalizeGrade(trimmed);
    final upper = norm.toUpperCase();
    if (_twoLevelPassGrades.contains(upper) ||
        _deferredGrades.contains(norm)) {
      return null;
    }

    final map = switch (standard) {
      LevelScoreStandard.njustTenLevel => _tenLevelScoreMap,
      LevelScoreStandard.fiveLevelMidpoint => _fiveLevelMidpointScoreMap,
    };
    return map[norm] ?? map[upper];
  }

  /// Concise display hint for non-numeric scores (returns null for plain numeric scores).
  static String? equivalentScoreHint(
    String raw, {
    LevelScoreStandard standard = LevelScoreStandard.njustTenLevel,
  }) {
    if (isRawNumeric(raw)) return null;
    if (isTwoLevelPass(raw)) return '计学分·不计均分';
    if (isDeferred(raw)) return '暂缓考核';
    final score = parseNumericScore(raw, standard: standard);
    if (score == null) return null;
    return '折合 ${score.toStringAsFixed(0)}分';
  }

  /// NJUST 5.0-scale grade point: `score >= 60 ? (score - 50) / 10 : 0`.
  static double? gradePointFromScoreText(
    String raw, {
    LevelScoreStandard standard = LevelScoreStandard.njustTenLevel,
  }) {
    final score = parseNumericScore(raw, standard: standard);
    if (score == null) return null;
    if (score < 60) return 0;
    return ((score - 50) / 10).clamp(1.0, 5.0);
  }

  /// NJUST 4.00-scale grade point from numeric score or Chinese/letter grade.
  static double? gpa4FromScoreText(String raw) {
    final trimmed = raw.trim();
    final score = double.tryParse(trimmed);
    if (score != null) {
      if (score >= 90) return 4.0;
      if (score >= 85) return 3.7;
      if (score >= 82) return 3.3;
      if (score >= 78) return 3.0;
      if (score >= 75) return 2.7;
      if (score >= 72) return 2.3;
      if (score >= 68) return 2.0;
      if (score >= 64) return 1.5;
      if (score >= 60) return 1.0;
      return 0.0;
    }

    final norm = _normalizeGrade(trimmed);
    final upper = norm.toUpperCase();
    if (_twoLevelPassGrades.contains(upper) ||
        _deferredGrades.contains(norm)) {
      return null;
    }
    return _levelGpa4Map[norm] ?? _levelGpa4Map[upper];
  }

  static int _attemptStatusRank(ScoreEntry e) {
    if (e.isPassed) return 2;
    if (!e.isFailed) return 1;
    return 0;
  }

  static bool _isBetterAttempt(ScoreEntry candidate, ScoreEntry current) {
    final rankA = _attemptStatusRank(candidate);
    final rankB = _attemptStatusRank(current);
    if (rankA != rankB) return rankA > rankB;

    final gpaA = candidate.effectiveGpa ?? -1;
    final gpaB = current.effectiveGpa ?? -1;
    if (gpaA != gpaB) return gpaA > gpaB;

    final numA = candidate.numericScore ?? -1;
    final numB = current.numericScore ?? -1;
    if (numA != numB) return numA > numB;

    return candidate.semester.compareTo(current.semester) > 0;
  }

  /// Keeps one attempt per course (passed beats deferred/failed, then higher
  /// grade point, higher numeric score, and later semester on ties) so a failed
  /// attempt plus its retake/makeup count only once. Simulated entries and rows
  /// without a course code or name are kept as-is.
  static List<ScoreEntry> bestAttempts(Iterable<ScoreEntry> entries) {
    final best = <String, ScoreEntry>{};
    final passthrough = <ScoreEntry>[];
    for (final e in entries) {
      if (!e.included) continue;
      final key = e.courseCode.trim().isNotEmpty
          ? 'code:${e.courseCode.trim()}'
          : 'name:${e.courseName.trim()}';
      if (e.isSimulated || key == 'name:') {
        passthrough.add(e);
        continue;
      }
      final current = best[key];
      if (current == null || _isBetterAttempt(e, current)) {
        best[key] = e;
      }
    }
    return [...best.values, ...passthrough];
  }

  static GpaSummary compute(
    Iterable<ScoreEntry> entries, {
    LevelScoreStandard standard = LevelScoreStandard.njustTenLevel,
    bool bestAttemptOnly = false,
  }) {
    if (bestAttemptOnly) entries = bestAttempts(entries);
    var gpa5Weighted = 0.0;
    var gpa5Credits = 0.0;
    var gpa4Weighted = 0.0;
    var gpa4Credits = 0.0;
    var scoreWeighted = 0.0;
    var scoreCredits = 0.0;
    var totalCredits = 0.0;
    var passedCredits = 0.0;
    var count = 0;
    var passedCount = 0;
    var failedCount = 0;

    for (final entry in entries) {
      if (!entry.included) continue;
      count++;
      totalCredits += entry.credit;
      if (entry.isPassed) {
        passedCount++;
        passedCredits += entry.credit;
      } else if (entry.isFailed) {
        failedCount++;
      }
      if (entry.credit <= 0) continue;

      final gp5 = gradePointFromScoreText(entry.scoreText, standard: standard);
      if (gp5 != null) {
        gpa5Weighted += gp5 * entry.credit;
        gpa5Credits += entry.credit;
      }

      final gp4 = entry.effectiveGpa;
      if (gp4 != null) {
        gpa4Weighted += gp4 * entry.credit;
        gpa4Credits += entry.credit;
      }

      final numScore = entry.numericScoreWith(standard);
      if (numScore != null) {
        scoreWeighted += numScore * entry.credit;
        scoreCredits += entry.credit;
      }
    }

    if (count == 0) return GpaSummary.empty;
    return GpaSummary(
      gpa5Scale: gpa5Credits > 0 ? gpa5Weighted / gpa5Credits : 0,
      gpa4Scale: gpa4Credits > 0 ? gpa4Weighted / gpa4Credits : 0,
      weightedAverage: scoreCredits > 0 ? scoreWeighted / scoreCredits : 0,
      totalCredits: totalCredits,
      passedCredits: passedCredits,
      courseCount: count,
      passedCount: passedCount,
      failedCount: failedCount,
      gpaCredits: gpa4Credits,
      scoreCredits: scoreCredits,
    );
  }
}
