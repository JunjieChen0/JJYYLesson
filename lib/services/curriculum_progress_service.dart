import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/course_block_data.dart';
import '../models/course_category_catalog.dart';
import '../models/curriculum_progress.dart';
import '../models/score_entry.dart';

/// Computes 7-category graduation credit completion from transcripts and active timetable.
class CurriculumProgressService {
  static const String _prefsTargetsKey = 'jjyy_curriculum_targets_v1';

  static const List<String> orderedCategories = [
    '专业课',
    '数理基础',
    '实验实践',
    '外语',
    '思政',
    '通识素质',
    '体育',
  ];

  static String _normKey(String code, String name) {
    final c = code.trim().replaceAll(RegExp(r'\s+'), '').toUpperCase();
    if (c.isNotEmpty) return 'C:$c';
    final n = name.trim().replaceAll(RegExp(r'\s+'), '');
    return 'N:$n';
  }

  /// Resolves an NJUST course into one of the 7 canonical categories.
  static String resolveCategory({
    required String courseCode,
    required String courseName,
    String courseAttribute = '',
    String courseNature = '',
    CourseCategoryCatalog catalog = CourseCategoryCatalog.empty,
  }) {
    final fromCatalog = catalog.resolveCategory(courseCode: courseCode);
    if (fromCatalog != null && fromCatalog.isNotEmpty) {
      return fromCatalog;
    }

    final text = '$courseName $courseNature $courseAttribute';
    if (RegExp(r'体育|体测|健美操|游泳|篮球|足球|排球|羽毛球|乒乓球|太极|武术|健身').hasMatch(text)) {
      return '体育';
    }
    if (RegExp(r'思想|马克思|毛概|习概|习近平|近代史|史纲|形势与政策|军事|军训|思政|伦理与法治').hasMatch(text)) {
      return '思政';
    }
    if (RegExp(r'英语|大学外语|日语|德语|法语|俄语|韩语|雅思|托福').hasMatch(text)) {
      return '外语';
    }
    if (RegExp(r'实验|实训|实习|课程设计|课设|毕业设计|毕设|金工|电工电子|实践|创新创业实践').hasMatch(text)) {
      return '实验实践';
    }
    if (RegExp(r'高等数学|高数|数学分析|线性代数|概率论|数理统计|复变函数|积分变换|计算方法|大学物理|普通物理|离散数学')
        .hasMatch(text)) {
      return '数理基础';
    }
    if (RegExp(r'通识|公选|任意选修|任选|审美|艺术|音乐|心理|文学|鉴赏|博雅').hasMatch(text)) {
      return '通识素质';
    }
    return '专业课';
  }

  static bool _isElectiveAttribute(String attr, String category) {
    if (attr.contains('选')) return true;
    if (attr.contains('必') || attr.contains('实践') || attr.contains('限')) {
      return false;
    }
    return category == '通识素质';
  }

  static CurriculumProgressSummary compute({
    required List<ScoreEntry> scores,
    required List<CourseBlockData> currentCourses,
    required CourseCategoryCatalog catalog,
    required CurriculumTargetConfig targets,
  }) {
    final passedMap = <String, _DedupScoreRecord>{};

    for (final s in scores) {
      if (!s.included || !s.isPassed || s.isDeferred || s.credit <= 0) continue;
      final key = _normKey(s.courseCode, s.courseName);
      if (key == 'N:') continue;
      final cat = resolveCategory(
        courseCode: s.courseCode,
        courseName: s.courseName,
        courseAttribute: s.courseAttribute,
        courseNature: s.courseNature,
        catalog: catalog,
      );
      final existing = passedMap[key];
      if (existing == null || s.credit > existing.credit) {
        passedMap[key] = _DedupScoreRecord(
          credit: s.credit,
          category: cat,
          isElective: _isElectiveAttribute(s.courseAttribute, cat),
        );
      }
    }

    final completedByCat = <String, double>{
      for (final c in orderedCategories) c: 0.0,
    };
    final completedCountByCat = <String, int>{
      for (final c in orderedCategories) c: 0,
    };
    var completedTotal = 0.0;
    var completedRequired = 0.0;
    var completedElective = 0.0;

    for (final rec in passedMap.values) {
      completedTotal += rec.credit;
      if (rec.isElective) {
        completedElective += rec.credit;
      } else {
        completedRequired += rec.credit;
      }
      completedByCat[rec.category] =
          (completedByCat[rec.category] ?? 0.0) + rec.credit;
      completedCountByCat[rec.category] =
          (completedCountByCat[rec.category] ?? 0) + 1;
    }

    // Current in-progress courses from synced timetable (excluding custom & passed courses).
    final activeMap = <String, _DedupCourseRecord>{};
    for (final c in currentCourses) {
      if (c.isCustom) continue;
      final credits = c.credits ?? 0.0;
      if (credits <= 0) continue;
      final key = _normKey(c.courseCode, c.name);
      if (key == 'N:' || passedMap.containsKey(key)) continue;
      final cat = (c.category != null && c.category!.trim().isNotEmpty)
          ? c.category!.trim()
          : resolveCategory(
              courseCode: c.courseCode,
              courseName: c.name,
              catalog: catalog,
            );
      final canonicalCat = orderedCategories.contains(cat) ? cat : '专业课';
      final existing = activeMap[key];
      if (existing == null || credits > existing.credit) {
        activeMap[key] = _DedupCourseRecord(
          credit: credits,
          category: canonicalCat,
        );
      }
    }

    final inProgressByCat = <String, double>{
      for (final c in orderedCategories) c: 0.0,
    };
    final inProgressCountByCat = <String, int>{
      for (final c in orderedCategories) c: 0,
    };
    var inProgressTotal = 0.0;

    for (final rec in activeMap.values) {
      inProgressTotal += rec.credit;
      inProgressByCat[rec.category] =
          (inProgressByCat[rec.category] ?? 0.0) + rec.credit;
      inProgressCountByCat[rec.category] =
          (inProgressCountByCat[rec.category] ?? 0) + 1;
    }

    final categories = orderedCategories.map((cat) {
      return CategoryCreditProgress(
        category: cat,
        completedCredits: completedByCat[cat] ?? 0.0,
        inProgressCredits: inProgressByCat[cat] ?? 0.0,
        targetCredits: targets.categoryTargets[cat] ?? 0.0,
        completedCount: completedCountByCat[cat] ?? 0,
        inProgressCount: inProgressCountByCat[cat] ?? 0,
      );
    }).toList();

    return CurriculumProgressSummary(
      completedTotalCredits: completedTotal,
      inProgressTotalCredits: inProgressTotal,
      completedRequiredCredits: completedRequired,
      completedElectiveCredits: completedElective,
      uniquePassedCourseCount: passedMap.length,
      inProgressCourseCount: activeMap.length,
      categories: categories,
      config: targets,
    );
  }

  static Future<CurriculumTargetConfig> loadTargets() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsTargetsKey);
    if (raw == null || raw.isEmpty) return const CurriculumTargetConfig();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return CurriculumTargetConfig.fromJson(decoded);
      }
    } catch (_) {}
    return const CurriculumTargetConfig();
  }

  static Future<void> saveTargets(CurriculumTargetConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsTargetsKey, jsonEncode(config.toJson()));
  }
}

class _DedupScoreRecord {
  const _DedupScoreRecord({
    required this.credit,
    required this.category,
    required this.isElective,
  });
  final double credit;
  final String category;
  final bool isElective;
}

class _DedupCourseRecord {
  const _DedupCourseRecord({
    required this.credit,
    required this.category,
  });
  final double credit;
  final String category;
}
