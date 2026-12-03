/// User-configurable or JWC-imported graduation credit targets across course categories.
class CurriculumTargetConfig {
  const CurriculumTargetConfig({
    this.totalRequiredCredits = 165.0,
    this.requiredCourseCredits = 115.0,
    this.electiveCourseCredits = 50.0,
    this.categoryTargets = defaultCategoryTargets,
    this.syncedFromJwc = false,
    this.updatedAtIso = '',
  });

  static const Map<String, double> defaultCategoryTargets = {
    '专业课': 65.0,
    '实验实践': 22.0,
    '数理基础': 28.0,
    '外语': 12.0,
    '思政': 16.0,
    '体育': 4.0,
    '通识素质': 18.0,
  };

  final double totalRequiredCredits;
  final double requiredCourseCredits;
  final double electiveCourseCredits;
  final Map<String, double> categoryTargets;
  final bool syncedFromJwc;
  final String updatedAtIso;

  CurriculumTargetConfig copyWith({
    double? totalRequiredCredits,
    double? requiredCourseCredits,
    double? electiveCourseCredits,
    Map<String, double>? categoryTargets,
    bool? syncedFromJwc,
    String? updatedAtIso,
  }) {
    return CurriculumTargetConfig(
      totalRequiredCredits: totalRequiredCredits ?? this.totalRequiredCredits,
      requiredCourseCredits:
          requiredCourseCredits ?? this.requiredCourseCredits,
      electiveCourseCredits:
          electiveCourseCredits ?? this.electiveCourseCredits,
      categoryTargets: categoryTargets ?? this.categoryTargets,
      syncedFromJwc: syncedFromJwc ?? this.syncedFromJwc,
      updatedAtIso: updatedAtIso ?? this.updatedAtIso,
    );
  }

  Map<String, dynamic> toJson() => {
        'totalRequiredCredits': totalRequiredCredits,
        'requiredCourseCredits': requiredCourseCredits,
        'electiveCourseCredits': electiveCourseCredits,
        'categoryTargets': categoryTargets,
        'syncedFromJwc': syncedFromJwc,
        'updatedAtIso': updatedAtIso,
      };

  factory CurriculumTargetConfig.fromJson(Map<String, dynamic> json) {
    final rawMap = json['categoryTargets'];
    final targets = Map<String, double>.from(defaultCategoryTargets);
    if (rawMap is Map) {
      for (final entry in rawMap.entries) {
        final v = (entry.value as num?)?.toDouble();
        if (v != null && v >= 0) {
          targets[entry.key.toString()] = v;
        }
      }
    }
    return CurriculumTargetConfig(
      totalRequiredCredits:
          (json['totalRequiredCredits'] as num?)?.toDouble() ?? 165.0,
      requiredCourseCredits:
          (json['requiredCourseCredits'] as num?)?.toDouble() ?? 115.0,
      electiveCourseCredits:
          (json['electiveCourseCredits'] as num?)?.toDouble() ?? 50.0,
      categoryTargets: targets,
      syncedFromJwc: json['syncedFromJwc'] as bool? ?? false,
      updatedAtIso: json['updatedAtIso'] as String? ?? '',
    );
  }
}

/// Credit progress for one of the 7 NJUST course classification categories.
class CategoryCreditProgress {
  const CategoryCreditProgress({
    required this.category,
    required this.completedCredits,
    required this.inProgressCredits,
    required this.targetCredits,
    required this.completedCount,
    required this.inProgressCount,
  });

  final String category;
  final double completedCredits;
  final double inProgressCredits;
  final double targetCredits;
  final int completedCount;
  final int inProgressCount;

  double get remainingCredits =>
      (targetCredits - completedCredits).clamp(0.0, double.infinity);

  double get completedRatio => targetCredits <= 0
      ? (completedCredits > 0 ? 1.0 : 0.0)
      : (completedCredits / targetCredits).clamp(0.0, 1.0);

  double get projectedRatio => targetCredits <= 0
      ? ((completedCredits + inProgressCredits) > 0 ? 1.0 : 0.0)
      : ((completedCredits + inProgressCredits) / targetCredits).clamp(0.0, 1.0);
}

/// Aggregated degree/curriculum completion breakdown computed from grades & timetable.
class CurriculumProgressSummary {
  const CurriculumProgressSummary({
    required this.completedTotalCredits,
    required this.inProgressTotalCredits,
    required this.completedRequiredCredits,
    required this.completedElectiveCredits,
    required this.uniquePassedCourseCount,
    required this.inProgressCourseCount,
    required this.categories,
    required this.config,
  });

  final double completedTotalCredits;
  final double inProgressTotalCredits;
  final double completedRequiredCredits;
  final double completedElectiveCredits;
  final int uniquePassedCourseCount;
  final int inProgressCourseCount;
  final List<CategoryCreditProgress> categories;
  final CurriculumTargetConfig config;

  double get remainingCredits =>
      (config.totalRequiredCredits - completedTotalCredits)
          .clamp(0.0, double.infinity);

  double get overallRatio => config.totalRequiredCredits <= 0
      ? 0.0
      : (completedTotalCredits / config.totalRequiredCredits).clamp(0.0, 1.0);

  double get projectedRatio => config.totalRequiredCredits <= 0
      ? 0.0
      : ((completedTotalCredits + inProgressTotalCredits) /
              config.totalRequiredCredits)
          .clamp(0.0, 1.0);
}
