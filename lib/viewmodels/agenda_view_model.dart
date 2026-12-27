import 'package:flutter/foundation.dart';

import '../models/agenda_models.dart';
import '../models/lab_models.dart';
import '../repositories/agenda_repository.dart';

/// The user's own tasks and the kept deadlines of the lab system.
class AgendaViewModel extends ChangeNotifier {
  AgendaViewModel({required this._repository});

  final AgendaRepository _repository;
  List<AgendaTask> _tasks = const [];
  List<LabDeadline> _labs = const [];

  /// True while demo data is shown: edits stay in memory and never reach disk.
  bool _inMemoryOnly = false;

  List<AgendaTask> get tasks => List.unmodifiable(_tasks);
  List<LabDeadline> get labs => List.unmodifiable(_labs);

  Future<void> initialize() async {
    _inMemoryOnly = false;
    _tasks = await _repository.loadTasks();
    _labs = await _repository.loadLabs();
    notifyListeners();
  }

  Future<void> addTask(AgendaTask task) => replaceTasks([..._tasks, task]);

  Future<void> updateTask(AgendaTask task) => replaceTasks([
        for (final other in _tasks) other.id == task.id ? task : other,
      ]);

  Future<void> deleteTask(String id) =>
      replaceTasks([for (final task in _tasks) if (task.id != id) task]);

  Future<void> toggleTask(TaskEntry entry) => replaceTasks([
        for (final task in _tasks)
          task.id == entry.task.id
              ? task.withDone(entry.day, isDone: !entry.isDone)
              : task,
      ]);

  Future<void> replaceTasks(List<AgendaTask> tasks) async {
    _tasks = [...tasks];
    if (!_inMemoryOnly) await _repository.saveTasks(_tasks);
    notifyListeners();
  }

  Future<void> toggleLab(LabDeadline lab) => replaceLabs([
        for (final other in _labs)
          other.id == lab.id ? other.withDone(isDone: !lab.isDone) : other,
      ]);

  Future<void> replaceLabs(List<LabDeadline> labs) async {
    _labs = [...labs];
    if (!_inMemoryOnly) await _repository.saveLabs(_labs);
    notifyListeners();
  }

  /// Takes over what the lab system says about the course on [table].
  Future<void> saveLabTable(LabTable<LabTask> table) => _mergeLabs([
        for (final lab in _labs)
          if (lab.courseId != table.course) lab,
        ...deadlinesOf(table),
      ]);

  /// Takes over all courses; one that is gone is dropped.
  Future<void> saveLabTables(List<LabTable<LabTask>> tables) =>
      _mergeLabs([for (final table in tables) ...deadlinesOf(table)]);

  /// Keeps what the user has ticked off.
  Future<void> _mergeLabs(List<LabDeadline> labs) {
    final done = {
      for (final lab in _labs)
        if (lab.isDone) lab.id,
    };
    return replaceLabs([
      for (final lab in labs) lab.withDone(isDone: done.contains(lab.id)),
    ]);
  }

  /// The open deadlines on [table].
  static List<LabDeadline> deadlinesOf(LabTable<LabTask> table) {
    final label = table.courses
        .where((option) => option.value == table.course)
        .firstOrNull
        ?.label;
    if (label == null) return const [];
    return [
      for (final task in table.rows)
        if (!task.isDone)
          for (final (text, isReport) in [
            (task.previewDue, false),
            (task.reportDue, true),
          ])
            if (DateTime.tryParse(text) case final due?)
              LabDeadline(
                courseId: table.course,
                course: labCourseName(label),
                name: task.name,
                due: agendaDay(due),
                isReport: isReport,
              ),
    ];
  }

  Future<void> clearAll() async {
    await replaceTasks(const []);
    await replaceLabs(const []);
  }

  /// Shows [tasks] without touching what is on disk.
  void setDemoTasksInMemory(List<AgendaTask> tasks) {
    _inMemoryOnly = true;
    _tasks = [...tasks];
    _labs = const [];
    notifyListeners();
  }
}
