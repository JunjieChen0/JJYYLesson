import 'package:flutter/foundation.dart';

import '../models/course_note.dart';
import '../repositories/course_notes_repository.dart';

class CourseNotesViewModel extends ChangeNotifier {
  CourseNotesViewModel({required CourseNotesRepository repository})
      : _repository = repository;

  final CourseNotesRepository _repository;
  Map<String, CourseNoteData> _notes = {};

  /// True while demo data is shown: edits stay in memory and never reach disk.
  bool _inMemoryOnly = false;

  Future<void> _persist(Future<void> Function() write) async {
    if (_inMemoryOnly) return;
    await write();
  }

  List<CourseNoteData> get allNotes => List.unmodifiable(_notes.values);

  Set<String> get coursesWithPendingTodos => {
        for (final entry in _notes.entries)
          if (entry.value.hasPendingTodos) entry.key,
      };

  CourseNoteData noteFor(String courseName) {
    final key = CourseNoteData.keyForName(courseName);
    return _notes[key] ?? CourseNoteData(courseKey: key);
  }

  int pendingCountFor(String courseName) => noteFor(courseName).pendingTodoCount;

  Future<void> initialize() async {
    _inMemoryOnly = false;
    _notes = await _repository.loadNotes();
    notifyListeners();
  }

  Future<void> saveNoteMetadata(
    String courseName, {
    required String noteText,
    required String teacherContact,
    required String groupNumber,
  }) async {
    final key = CourseNoteData.keyForName(courseName);
    if (key.isEmpty) return;
    final current = noteFor(courseName);
    final updated = current.copyWith(
      courseKey: key,
      noteText: noteText.trim(),
      teacherContact: teacherContact.trim(),
      groupNumber: groupNumber.trim(),
    );
    await _commitEntry(key, updated);
  }

  Future<void> addTodo(
    String courseName,
    String title, {
    DateTime? dueDate,
  }) async {
    final cleanTitle = title.trim();
    final key = CourseNoteData.keyForName(courseName);
    if (key.isEmpty || cleanTitle.isEmpty) return;
    final current = noteFor(courseName);
    final todo = CourseTodoItem(
      id: 'todo_${DateTime.now().microsecondsSinceEpoch}',
      title: cleanTitle,
      dueDate: dueDate,
    );
    await _commitEntry(
      key,
      current.copyWith(courseKey: key, todos: [...current.todos, todo]),
    );
  }

  Future<void> toggleTodo(String courseName, String todoId) async {
    final key = CourseNoteData.keyForName(courseName);
    final current = _notes[key];
    if (current == null) return;
    final nextTodos = [
      for (final todo in current.todos)
        if (todo.id == todoId) todo.copyWith(completed: !todo.completed) else todo,
    ];
    await _commitEntry(key, current.copyWith(todos: nextTodos));
  }

  Future<void> deleteTodo(String courseName, String todoId) async {
    final key = CourseNoteData.keyForName(courseName);
    final current = _notes[key];
    if (current == null) return;
    final nextTodos = current.todos.where((t) => t.id != todoId).toList();
    await _commitEntry(key, current.copyWith(todos: nextTodos));
  }

  Future<void> replaceAll(Iterable<CourseNoteData> notes) async {
    final next = <String, CourseNoteData>{};
    for (final note in notes) {
      final key = CourseNoteData.keyForName(note.courseKey);
      if (key.isNotEmpty && !note.isEmpty) {
        next[key] = note.copyWith(courseKey: key);
      }
    }
    _notes = next;
    await _persist(() => _repository.saveNotes(_notes));
    notifyListeners();
  }

  Future<void> clearAll() async {
    _notes = {};
    await _persist(() => _repository.saveNotes(_notes));
    notifyListeners();
  }

  Future<void> _commitEntry(String key, CourseNoteData updated) async {
    final next = Map<String, CourseNoteData>.from(_notes);
    if (updated.isEmpty) {
      next.remove(key);
    } else {
      next[key] = updated;
    }
    _notes = next;
    await _persist(() => _repository.saveNotes(_notes));
    notifyListeners();
  }

  /// Populates temporary demo notes/todos in memory without modifying disk storage.
  void setDemoNotesInMemory(Map<String, CourseNoteData> notes) {
    _inMemoryOnly = true;
    _notes = Map<String, CourseNoteData>.from(notes);
    notifyListeners();
  }
}
