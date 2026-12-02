import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/course_note.dart';

class CourseNotesRepository {
  static const String _keyCourseNotes = 'njust_course_notes_v1';

  Future<Map<String, CourseNoteData>> loadNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyCourseNotes);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      final result = <String, CourseNoteData>{};
      if (decoded is List<dynamic>) {
        for (final item in decoded.whereType<Map<String, dynamic>>()) {
          final note = CourseNoteData.fromJson(item);
          if (note.courseKey.isNotEmpty && !note.isEmpty) {
            result[note.courseKey] = note;
          }
        }
      } else if (decoded is Map<String, dynamic>) {
        for (final entry in decoded.entries) {
          if (entry.value is Map<String, dynamic>) {
            final note = CourseNoteData.fromJson(
              entry.value as Map<String, dynamic>,
            );
            final key = note.courseKey.isNotEmpty ? note.courseKey : entry.key;
            if (key.isNotEmpty && !note.isEmpty) {
              result[key] = note.copyWith(courseKey: key);
            }
          }
        }
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  Future<void> saveNotes(Map<String, CourseNoteData> notes) async {
    final prefs = await SharedPreferences.getInstance();
    final compact = notes.values
        .where((n) => n.courseKey.isNotEmpty && !n.isEmpty)
        .map((n) => n.toJson())
        .toList();
    await prefs.setString(_keyCourseNotes, jsonEncode(compact));
  }
}
