import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/course_adjustment.dart';
import '../models/course_block_data.dart';
import '../models/schedule_result.dart';
import 'json_list_store.dart';

class ScheduleRepository {
  static const String _keySchedule = 'njust_schedule_result_v1';
  static const String _keyCustomCourses = 'custom_courses';
  static const String _keyAdjustments = 'course_adjustments';

  Future<ScheduleResult?> loadSchedule() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keySchedule);
    if (raw == null || raw.isEmpty) return null;
    try {
      return ScheduleResult.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSchedule(ScheduleResult result) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keySchedule, jsonEncode(result.toJson()));
  }

  Future<List<CourseBlockData>> loadCustomCourses() =>
      JsonListStore.load(_keyCustomCourses, CourseBlockData.fromJson);

  Future<void> saveCustomCourses(List<CourseBlockData> courses) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyCustomCourses,
      jsonEncode(courses.map((c) => c.toJson()).toList()),
    );
  }

  Future<List<CourseAdjustment>> loadAdjustments() =>
      JsonListStore.load(_keyAdjustments, CourseAdjustment.fromJson);

  Future<void> saveAdjustments(List<CourseAdjustment> adjustments) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyAdjustments,
      jsonEncode(adjustments.map((a) => a.toJson()).toList()),
    );
  }
}
