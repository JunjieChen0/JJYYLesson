/// Represents a single homework / DDL / todo task attached to a course.
class CourseTodoItem {
  const CourseTodoItem({
    required this.id,
    required this.title,
    this.dueDate,
    this.completed = false,
  });

  final String id;
  final String title;
  final DateTime? dueDate;
  final bool completed;

  bool isOverdueAt(DateTime now) {
    final due = dueDate;
    if (due == null || completed) return false;
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(due.year, due.month, due.day);
    return dueDay.isBefore(today);
  }

  CourseTodoItem copyWith({
    String? id,
    String? title,
    DateTime? dueDate,
    bool clearDueDate = false,
    bool? completed,
  }) {
    return CourseTodoItem(
      id: id ?? this.id,
      title: title ?? this.title,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      completed: completed ?? this.completed,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'dueDate': dueDate?.toIso8601String(),
        'completed': completed,
      };

  factory CourseTodoItem.fromJson(Map<String, dynamic> json) {
    return CourseTodoItem(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      dueDate: json['dueDate'] != null
          ? DateTime.tryParse(json['dueDate'].toString())
          : null,
      completed: (json['completed'] as bool?) ?? false,
    );
  }
}

/// Persistent notes, contacts, group numbers, and DDL tasks for a course.
class CourseNoteData {
  const CourseNoteData({
    required this.courseKey,
    this.noteText = '',
    this.teacherContact = '',
    this.groupNumber = '',
    this.todos = const [],
  });

  final String courseKey;
  final String noteText;
  final String teacherContact;
  final String groupNumber;
  final List<CourseTodoItem> todos;

  static String keyForName(String courseName) => courseName.trim();

  int get pendingTodoCount => todos.where((t) => !t.completed).length;

  bool get hasPendingTodos => pendingTodoCount > 0;

  bool get isEmpty =>
      noteText.trim().isEmpty &&
      teacherContact.trim().isEmpty &&
      groupNumber.trim().isEmpty &&
      todos.isEmpty;

  CourseNoteData copyWith({
    String? courseKey,
    String? noteText,
    String? teacherContact,
    String? groupNumber,
    List<CourseTodoItem>? todos,
  }) {
    return CourseNoteData(
      courseKey: courseKey ?? this.courseKey,
      noteText: noteText ?? this.noteText,
      teacherContact: teacherContact ?? this.teacherContact,
      groupNumber: groupNumber ?? this.groupNumber,
      todos: todos ?? this.todos,
    );
  }

  Map<String, dynamic> toJson() => {
        'courseKey': courseKey,
        'noteText': noteText,
        'teacherContact': teacherContact,
        'groupNumber': groupNumber,
        'todos': todos.map((t) => t.toJson()).toList(),
      };

  factory CourseNoteData.fromJson(Map<String, dynamic> json) {
    final rawTodos = (json['todos'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(CourseTodoItem.fromJson)
            .where((t) => t.title.trim().isNotEmpty)
            .toList() ??
        const <CourseTodoItem>[];
    return CourseNoteData(
      courseKey: (json['courseKey'] as String?) ?? '',
      noteText: (json['noteText'] as String?) ?? '',
      teacherContact: (json['teacherContact'] as String?) ?? '',
      groupNumber: (json['groupNumber'] as String?) ?? '',
      todos: rawTodos,
    );
  }
}
