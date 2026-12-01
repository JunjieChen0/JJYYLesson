import 'package:flutter/material.dart';

import '../models/score_entry.dart';

class ScoreEditDialog {
  const ScoreEditDialog._();

  static Future<String?> editScore(
    BuildContext context, {
    required ScoreEntry entry,
  }) async {
    final ctrl = TextEditingController(text: entry.scoreText);
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('修改模拟成绩：${entry.courseName}'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: '分数或等级',
            hintText: '例如：90 或 优 / 良',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('确定'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    return (res != null && res.isNotEmpty) ? res : null;
  }

  static Future<ScoreEntry?> addSimulated(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final scoreCtrl = TextEditingController(text: '90');
    final creditCtrl = TextEditingController(text: '2.0');
    final semCtrl = TextEditingController(text: '模拟学期');

    final res = await showDialog<ScoreEntry>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新增模拟课程成绩'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: '课程名称'),
              ),
              TextField(
                controller: scoreCtrl,
                decoration: const InputDecoration(
                  labelText: '成绩 (0-100 或 优/良/中/及格)',
                ),
              ),
              TextField(
                controller: creditCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: '学分'),
              ),
              TextField(
                controller: semCtrl,
                decoration: const InputDecoration(labelText: '学期标签'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              final score = scoreCtrl.text.trim();
              final credit = double.tryParse(creditCtrl.text.trim()) ?? 0;
              if (name.isEmpty || score.isEmpty || credit <= 0) return;
              Navigator.pop(
                ctx,
                ScoreEntry(
                  id: 'sim_${DateTime.now().microsecondsSinceEpoch}',
                  semester: semCtrl.text.trim().isEmpty
                      ? '模拟学期'
                      : semCtrl.text.trim(),
                  courseName: name,
                  scoreText: score,
                  credit: credit,
                  isSimulated: true,
                ),
              );
            },
            child: const Text('添加'),
          ),
        ],
      ),
    );

    nameCtrl.dispose();
    scoreCtrl.dispose();
    creditCtrl.dispose();
    semCtrl.dispose();
    return res;
  }
}
