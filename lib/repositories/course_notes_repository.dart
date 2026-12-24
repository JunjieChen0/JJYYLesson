import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/course_note.dart';
import 'json_list_store.dart';

class CourseNotesRepository {
  static const String _keyCourseNotes = 'njust_course_notes_v1';

  Future<Map<String, CourseNoteData>> loadNotes() async {
    final notes = await JsonListStore.load(
      _keyCourseNotes,
      CourseNoteData.fromJson,
      itemsOf: (decoded) => decoded is Map<String, dynamic>
          ? decoded.entries.map(_withCourseKey).toList()
          : decoded as List<dynamic>,
    );
    return {
      for (final note in notes)
        if (note.courseKey.isNotEmpty && !note.isEmpty) note.courseKey: note,
    };
  }

  /// Older versions stored a map from course to note.
  static Object? _withCourseKey(MapEntry<String, dynamic> entry) {
    final note = entry.value;
    if (note is! Map<String, dynamic>) return note;
    return (note['courseKey'] ?? '') == ''
        ? {...note, 'courseKey': entry.key}
        : note;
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
