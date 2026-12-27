import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/agenda_models.dart';
import 'json_list_store.dart';

class AgendaRepository {
  static const String tasksKey = 'njust_agenda_tasks_v1';
  static const String _labsKey = 'njust_agenda_labs_v1';

  Future<List<AgendaTask>> loadTasks() =>
      JsonListStore.load(tasksKey, AgendaTask.fromJson);

  Future<void> saveTasks(List<AgendaTask> tasks) =>
      _save(tasksKey, [for (final task in tasks) task.toJson()]);

  Future<List<LabDeadline>> loadLabs() =>
      JsonListStore.load(_labsKey, LabDeadline.fromJson);

  Future<void> saveLabs(List<LabDeadline> labs) =>
      _save(_labsKey, [for (final lab in labs) lab.toJson()]);

  Future<void> _save(String key, List<Map<String, dynamic>> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(items));
  }
}
