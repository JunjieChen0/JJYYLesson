import 'dart:convert';

/// Offline catalog mapping NJUST course codes and departments to categories.
class CourseCategoryCatalog {
  const CourseCategoryCatalog({
    required this.categories,
    required this.departments,
    required this.courses,
  });

  final List<String> categories;
  final Map<String, int> departments;
  final Map<String, int> courses;

  static const CourseCategoryCatalog empty = CourseCategoryCatalog(
    categories: [],
    departments: {},
    courses: {},
  );

  factory CourseCategoryCatalog.fromJsonString(String raw) {
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final cats = (map['categories'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const <String>[];
    final depts = <String, int>{};
    if (map['departments'] is Map<String, dynamic>) {
      for (final entry in (map['departments'] as Map<String, dynamic>).entries) {
        if (entry.value is num) {
          depts[entry.key] = (entry.value as num).toInt();
        }
      }
    }
    final courseMap = <String, int>{};
    if (map['courses'] is Map<String, dynamic>) {
      for (final entry in (map['courses'] as Map<String, dynamic>).entries) {
        if (entry.value is num) {
          courseMap[entry.key] = (entry.value as num).toInt();
        }
      }
    }
    return CourseCategoryCatalog(
      categories: cats,
      departments: depts,
      courses: courseMap,
    );
  }

  String? resolveCategory({String? courseCode, String? department}) {
    if (courseCode != null) {
      final idx = courses[courseCode.trim()];
      if (idx != null && idx >= 0 && idx < categories.length) {
        return categories[idx];
      }
    }
    if (department != null) {
      final idx = departments[department.trim()];
      if (idx != null && idx >= 0 && idx < categories.length) {
        return categories[idx];
      }
    }
    return null;
  }
}
