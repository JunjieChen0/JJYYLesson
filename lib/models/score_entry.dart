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

  double? get numericScore => GpaCalculator.parseNumericScore(scoreText);

  double? get effectiveGpa =>
      gpa != null ? gpa!.clamp(0.0, 4.0) : GpaCalculator.gpa4FromScoreText(scoreText);

  bool get isPassed {
    final numScore = numericScore;
    if (numScore != null) return numScore >= 60;
    final clean = scoreText.trim();
    if (clean == '不及格' || clean == '未通过' || clean == '缺考' || clean == 'F') {
      return false;
    }
    return clean.isNotEmpty;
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
  });

  final double gpa5Scale;
  final double gpa4Scale;
  final double weightedAverage;
  final double totalCredits;
  final double passedCredits;
  final int courseCount;

  static const GpaSummary empty = GpaSummary(
    gpa5Scale: 0,
    gpa4Scale: 0,
    weightedAverage: 0,
    totalCredits: 0,
    passedCredits: 0,
    courseCount: 0,
  );
}

class GpaCalculator {
  const GpaCalculator._();

  static const Map<String, double> _levelScoreMap = {
    '优秀': 95,
    '优': 95,
    'A': 95,
    '良好': 85,
    '良': 85,
    'B': 85,
    '中等': 75,
    '中': 75,
    'C': 75,
    '及格': 65,
    '合格': 65,
    '通过': 75,
    'D': 65,
    '不及格': 0,
    '不合格': 0,
    '未通过': 0,
    '缺考': 0,
    'F': 0,
  };

  static double? parseNumericScore(String raw) {
    final clean = raw.trim();
    final direct = double.tryParse(clean);
    if (direct != null) return direct;
    return _levelScoreMap[clean];
  }

  /// NJUST 5.0-scale grade point: `score >= 60 ? (score - 50) / 10 : 0`.
  static double? gradePointFromScoreText(String raw) {
    final score = parseNumericScore(raw);
    if (score == null) return null;
    if (score < 60) return 0;
    return ((score - 50) / 10).clamp(1.0, 5.0);
  }

  static const Map<String, double> _levelGpa4Map = {
    '优秀': 4.0,
    '优': 4.0,
    'A': 4.0,
    'A-': 3.7,
    'B+': 3.3,
    '良好': 3.0,
    '良': 3.0,
    'B': 3.0,
    'B-': 2.7,
    'C+': 2.3,
    '中等': 2.0,
    '中': 2.0,
    'C': 2.0,
    '通过': 2.0,
    'C-': 1.5,
    '及格': 1.0,
    '合格': 1.0,
    'D': 1.0,
    '不及格': 0.0,
    '不合格': 0.0,
    '未通过': 0.0,
    '缺考': 0.0,
    'F': 0.0,
  };

  /// NJUST 4.00-scale grade point from numeric score or letter/Chinese grade.
  static double? gpa4FromScoreText(String raw) {
    final clean = raw.trim();
    final levelGpa = _levelGpa4Map[clean] ?? _levelGpa4Map[clean.toUpperCase()];
    if (levelGpa != null) return levelGpa;

    final score = double.tryParse(clean);
    if (score == null) return null;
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

  static GpaSummary compute(Iterable<ScoreEntry> entries) {
    var gpa5Weighted = 0.0;
    var gpa5Credits = 0.0;
    var gpa4Weighted = 0.0;
    var gpa4Credits = 0.0;
    var scoreWeighted = 0.0;
    var scoreCredits = 0.0;
    var totalCredits = 0.0;
    var passedCredits = 0.0;
    var count = 0;

    for (final entry in entries) {
      if (!entry.included) continue;
      count++;
      totalCredits += entry.credit;
      if (entry.isPassed) {
        passedCredits += entry.credit;
      }
      if (entry.credit <= 0) continue;

      final gp5 = gradePointFromScoreText(entry.scoreText);
      if (gp5 != null) {
        gpa5Weighted += gp5 * entry.credit;
        gpa5Credits += entry.credit;
      }

      final gp4 = entry.effectiveGpa;
      if (gp4 != null) {
        gpa4Weighted += gp4 * entry.credit;
        gpa4Credits += entry.credit;
      }

      final numScore = entry.numericScore;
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
    );
  }
}
