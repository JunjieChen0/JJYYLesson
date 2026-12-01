import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/course_category_catalog.dart';

/// Loads bundled static JSON assets (`course_categories.json` & `runtime_config.json`).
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

  static Future<String> loadDefaultProxyBaseUrl() async {
    try {
      final raw = await rootBundle.loadString('assets/runtime_config.json');
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return (map['proxyBaseUrl'] as String?) ?? '';
    } catch (_) {
      return '';
    }
  }
}
