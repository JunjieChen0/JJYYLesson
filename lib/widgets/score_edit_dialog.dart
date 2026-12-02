import 'package:flutter/material.dart';

import '../models/score_entry.dart';

class ScoreEditDialog {
  const ScoreEditDialog._();

  static const List<String> _quickGrades = [
    '优',
    '优-',
    '良+',
    '良',
    '良-',
    '中+',
    '中',
    '中-',
    '及格',
    '不及格',
    '通过',
  ];

  static Future<String?> editScore(
    BuildContext context, {
    required ScoreEntry entry,
    LevelScoreStandard levelStandard = LevelScoreStandard.njustTenLevel,
  }) async {
    final ctrl = TextEditingController(text: entry.scoreText);
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final current = ctrl.text.trim();
          return AlertDialog(
            title: Text(
              '修改模拟成绩：${entry.courseName}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: ctrl,
                    autofocus: true,
                    onChanged: (_) => setDialogState(() {}),
                    decoration: const InputDecoration(
                      labelText: '分数或等级',
                      hintText: '例如：90 或 优 / 良+ / 通过',
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildPreviewBanner(
                    ctx,
                    current,
                    levelStandard: levelStandard,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '常用等级快捷输入',
                    style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                          color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 6),
                  _buildQuickGradeWrap(
                    ctx,
                    current: current,
                    onSelect: (grade) {
                      ctrl.text = grade;
                      ctrl.selection = TextSelection.collapsed(
                        offset: grade.length,
                      );
                      setDialogState(() {});
                    },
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
                onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
                child: const Text('确定'),
              ),
            ],
          );
        },
      ),
    );
    ctrl.dispose();
    return (res != null && res.isNotEmpty) ? res : null;
  }

  static Future<ScoreEntry?> addSimulated(
    BuildContext context, {
    LevelScoreStandard levelStandard = LevelScoreStandard.njustTenLevel,
  }) async {
    final nameCtrl = TextEditingController();
    final scoreCtrl = TextEditingController(text: '90');
    final creditCtrl = TextEditingController(text: '2.0');
    final semCtrl = TextEditingController(text: '模拟学期');
    var attribute = '必修';

    final res = await showDialog<ScoreEntry>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final currentScore = scoreCtrl.text.trim();
          return AlertDialog(
            title: const Text('新增模拟课程成绩'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: '课程名称'),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: scoreCtrl,
                    onChanged: (_) => setDialogState(() {}),
                    decoration: const InputDecoration(
                      labelText: '成绩 (0-100 或 优/良/中/及格/通过)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildPreviewBanner(
                    ctx,
                    currentScore,
                    levelStandard: levelStandard,
                  ),
                  const SizedBox(height: 8),
                  _buildQuickGradeWrap(
                    ctx,
                    current: currentScore,
                    onSelect: (grade) {
                      scoreCtrl.text = grade;
                      scoreCtrl.selection = TextSelection.collapsed(
                        offset: grade.length,
                      );
                      setDialogState(() {});
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: creditCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: '学分'),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: semCtrl,
                    decoration: const InputDecoration(labelText: '学期标签'),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('必修'),
                        selected: attribute == '必修',
                        onSelected: (_) =>
                            setDialogState(() => attribute = '必修'),
                      ),
                      ChoiceChip(
                        label: const Text('选修'),
                        selected: attribute == '选修',
                        onSelected: (_) =>
                            setDialogState(() => attribute = '选修'),
                      ),
                    ],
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
                      courseAttribute: attribute,
                      isSimulated: true,
                    ),
                  );
                },
                child: const Text('添加'),
              ),
            ],
          );
        },
      ),
    );

    nameCtrl.dispose();
    scoreCtrl.dispose();
    creditCtrl.dispose();
    semCtrl.dispose();
    return res;
  }

  static Widget _buildPreviewBanner(
    BuildContext context,
    String rawScore, {
    required LevelScoreStandard levelStandard,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final gpa = GpaCalculator.gpa4FromScoreText(rawScore);
    final hint = GpaCalculator.equivalentScoreHint(
      rawScore,
      standard: levelStandard,
    );

    String text;
    if (rawScore.isEmpty) {
      text = '请输入百分制分数或南理工等级';
    } else if (GpaCalculator.isTwoLevelPass(rawScore)) {
      text = '二级制通过：计入已获学分，不计入均分与 4.00 绩点';
    } else if (GpaCalculator.isDeferred(rawScore)) {
      text = '缓考：暂不计入通过/挂科、均分与绩点';
    } else if (gpa != null) {
      text = hint != null
          ? '预览：4.00 绩点 ${gpa.toStringAsFixed(2)} · $hint'
          : '预览：4.00 绩点 ${gpa.toStringAsFixed(2)}';
    } else {
      text = '提示：当前输入未匹配标准数值或等级';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
      ),
    );
  }

  static Widget _buildQuickGradeWrap(
    BuildContext context, {
    required String current,
    required ValueChanged<String> onSelect,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final grade in _quickGrades)
          ChoiceChip(
            label: Text(grade),
            selected: current == grade,
            visualDensity: const VisualDensity(horizontal: -2, vertical: -3),
            labelStyle: TextStyle(
              fontSize: 12,
              fontWeight: current == grade ? FontWeight.w700 : FontWeight.w500,
              color: grade == '不及格' && current != grade ? scheme.error : null,
            ),
            onSelected: (_) => onSelect(grade),
          ),
      ],
    );
  }
}
