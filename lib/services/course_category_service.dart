import 'package:flutter/services.dart';

import '../models/course_category_catalog.dart';

/// Loads bundled static course category catalog (`course_categories.json`).
class CourseCategoryService {
  const CourseCategoryService._();

  static Future<CourseCategoryCatalog> loadCatalog() async {
    try {
      final raw = await rootBundle.loadString('assets/course_categories.json');
      return CourseCategoryCatalog.fromJsonString(raw);
    } catch (_) {
      return CourseCategoryCatalog.empty;
    }
  }
}
