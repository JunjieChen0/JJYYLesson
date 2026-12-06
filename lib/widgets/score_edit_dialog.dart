import 'package:material_ui/material_ui.dart';

import '../models/score_entry.dart';
import '../viewmodels/scores_view_model.dart';
import '../l10n/l10n.dart';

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
    final res = await showDialog<String>(
      context: context,
      builder: (_) => _ScoreEditDialogBody(
        entry: entry,
        levelStandard: levelStandard,
      ),
    );
    return (res != null && res.isNotEmpty) ? res : null;
  }

  static Future<ScoreEntry?> addSimulated(
    BuildContext context, {
    LevelScoreStandard levelStandard = LevelScoreStandard.njustTenLevel,
  }) {
    final localizedSim = context.l10n.scoresSimulatedSemester;
    return showDialog<ScoreEntry>(
      context: context,
      builder: (_) => _SimulatedScoreDialogBody(
        initialSemesterLabel: localizedSim,
        levelStandard: levelStandard,
      ),
    );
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
      text = context.l10n.scoreEditDialog33;
    } else if (GpaCalculator.isTwoLevelPass(rawScore)) {
      text = context.l10n.scoreEditDialog34;
    } else if (GpaCalculator.isDeferred(rawScore)) {
      text = context.l10n.scoreEditDialog35;
    } else if (gpa != null) {
      text = hint != null
          ? context.l10n.scoreEditDialog36(gpa.toStringAsFixed(2), hint)
          : context.l10n.scoreEditDialog37(gpa.toStringAsFixed(2));
    } else {
      text = context.l10n.scoreEditDialog38;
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

class _ScoreEditDialogBody extends StatefulWidget {
  const _ScoreEditDialogBody({
    required this.entry,
    required this.levelStandard,
  });

  final ScoreEntry entry;
  final LevelScoreStandard levelStandard;

  @override
  State<_ScoreEditDialogBody> createState() => _ScoreEditDialogBodyState();
}

class _ScoreEditDialogBodyState extends State<_ScoreEditDialogBody> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.entry.scoreText);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = _ctrl.text.trim();
    return AlertDialog(
      title: Text(
        context.l10n.scoreEditDialog11(widget.entry.courseName),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _ctrl,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: context.l10n.scoreEditDialog12,
                hintText: context.l10n.scoreEditDialog13,
              ),
            ),
            const SizedBox(height: 10),
            ScoreEditDialog._buildPreviewBanner(
              context,
              current,
              levelStandard: widget.levelStandard,
            ),
            const SizedBox(height: 12),
            Text(
              context.l10n.scoreEditDialog14,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 6),
            ScoreEditDialog._buildQuickGradeWrap(
              context,
              current: current,
              onSelect: (grade) {
                _ctrl.text = grade;
                _ctrl.selection = TextSelection.collapsed(
                  offset: grade.length,
                );
                setState(() {});
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.scoreEditDialog15),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _ctrl.text.trim()),
          child: Text(context.l10n.scoreEditDialog16),
        ),
      ],
    );
  }
}

class _SimulatedScoreDialogBody extends StatefulWidget {
  const _SimulatedScoreDialogBody({
    required this.initialSemesterLabel,
    required this.levelStandard,
  });

  final String initialSemesterLabel;
  final LevelScoreStandard levelStandard;

  @override
  State<_SimulatedScoreDialogBody> createState() =>
      _SimulatedScoreDialogBodyState();
}

class _SimulatedScoreDialogBodyState extends State<_SimulatedScoreDialogBody> {
  final _nameCtrl = TextEditingController();
  final _scoreCtrl = TextEditingController(text: '90');
  final _creditCtrl = TextEditingController(text: '2.0');
  late final TextEditingController _semCtrl;
  String _attribute = '必修';

  @override
  void initState() {
    super.initState();
    _semCtrl = TextEditingController(text: widget.initialSemesterLabel);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _scoreCtrl.dispose();
    _creditCtrl.dispose();
    _semCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentScore = _scoreCtrl.text.trim();
    return AlertDialog(
      title: Text(context.l10n.scoreEditDialog19),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(labelText: context.l10n.scoreEditDialog20),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _scoreCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: context.l10n.scoreEditDialog21,
              ),
            ),
            const SizedBox(height: 8),
            ScoreEditDialog._buildPreviewBanner(
              context,
              currentScore,
              levelStandard: widget.levelStandard,
            ),
            const SizedBox(height: 8),
            ScoreEditDialog._buildQuickGradeWrap(
              context,
              current: currentScore,
              onSelect: (grade) {
                _scoreCtrl.text = grade;
                _scoreCtrl.selection = TextSelection.collapsed(
                  offset: grade.length,
                );
                setState(() {});
              },
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _creditCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: context.l10n.scoreEditDialog22),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _semCtrl,
              decoration: InputDecoration(labelText: context.l10n.scoreEditDialog23),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: Text(context.l10n.scoreEditDialog24),
                  selected: _attribute == '必修',
                  onSelected: (_) => setState(() => _attribute = '必修'),
                ),
                ChoiceChip(
                  label: Text(context.l10n.scoreEditDialog27),
                  selected: _attribute == '选修',
                  onSelected: (_) => setState(() => _attribute = '选修'),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.scoreEditDialog30),
        ),
        FilledButton(
          onPressed: () {
            final name = _nameCtrl.text.trim();
            final score = _scoreCtrl.text.trim();
            final credit = double.tryParse(_creditCtrl.text.trim()) ?? 0;
            if (name.isEmpty || score.isEmpty || credit <= 0) return;
            final rawSem = _semCtrl.text.trim();
            final normalizedSem = (rawSem.isEmpty ||
                    rawSem == widget.initialSemesterLabel)
                ? ScoresViewModel.simulatedSemester
                : rawSem;
            Navigator.pop(
              context,
              ScoreEntry(
                id: 'sim_${DateTime.now().microsecondsSinceEpoch}',
                semester: normalizedSem,
                courseName: name,
                scoreText: score,
                credit: credit,
                courseAttribute: _attribute,
                isSimulated: true,
              ),
            );
          },
          child: Text(context.l10n.scoreEditDialog32),
        ),
      ],
    );
  }
}
