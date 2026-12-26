import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/lab_action_models.dart';
import '../widgets/school_site_widgets.dart';
import '../widgets/student_affairs_widgets.dart';
import 'lab_action_pages.dart';

/// Rates a lab with stars and a few words.
class LabRatingPage extends StatefulWidget {
  const LabRatingPage(this.lab, {super.key});

  final LabActionContext lab;

  @override
  State<LabRatingPage> createState() => _LabRatingPageState();
}

class _LabRatingPageState extends State<LabRatingPage> {
  final _loader = GlobalKey<XgLoaderState<LabRating>>();

  /// Chosen stars by field.
  Map<String, int> _stars = const {};
  final _texts = <String, TextEditingController>{};
  final _groupSize = TextEditingController();
  String? _book;
  bool _isFilled = false;
  bool _isSending = false;

  @override
  void dispose() {
    for (final text in _texts.values) {
      text.dispose();
    }
    _groupSize.dispose();
    super.dispose();
  }

  /// Refreshing keeps what the student has entered, as long as it can be sent.
  void _fill(LabRating rating) {
    final keepsInput = _isFilled && rating.canSubmit;
    _isFilled = true;
    for (final text in rating.texts) {
      final isNew = !_texts.containsKey(text.field);
      final controller =
          _texts.putIfAbsent(text.field, TextEditingController.new);
      if (isNew || !keepsInput) controller.text = text.text;
    }
    if (keepsInput) return;
    _stars = {for (final item in rating.items) item.field: item.stars};
    _groupSize.text = rating.groupSize;
    _book = rating.book;
  }

  /// What to send, or null while something is missing.
  Map<String, String>? _choicesFor(LabRating rating) {
    final size = int.tryParse(_groupSize.text.trim()) ?? 0;
    final book = _book;
    if (size < 1 || book == null) return null;
    if (rating.items.any((item) => (_stars[item.field] ?? 0) == 0)) return null;
    return {
      for (final item in rating.items)
        item.field: item.values[_stars[item.field]! - 1],
      for (final text in rating.texts)
        text.field: _texts[text.field]!.text.trim(),
      rating.groupSizeField: '$size',
      rating.bookField: book,
    };
  }

  Future<void> _submit(LabRating rating) async {
    if (_isSending) return;
    final l10n = context.l10n;
    final choices = _choicesFor(rating);
    if (choices == null) return showXgMessage(context, l10n.labRatingIncomplete);
    // From now on, so that a second tap does not ask again.
    setState(() => _isSending = true);
    final isSure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.labRatingSubmit),
        content: Text(l10n.labRatingConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.panCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.labRatingSubmit),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (isSure != true) return setState(() => _isSending = false);
    try {
      await AppScope.of(context).loginViewModel.runWithAutoRelogin(
            () => widget.lab.client.submitRating(rating, choices),
          );
      if (!mounted) return;
      showXgMessage(context, l10n.labRatingDone);
      _leave();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSending = false);
      showXgMessage(context, describeSiteError(context, e));
    }
  }

  /// Something else may have been opened on top in the meantime.
  void _leave() {
    final route = ModalRoute.of(context);
    if (route == null || !route.isActive) return;
    if (route.isCurrent) return Navigator.pop(context);
    Navigator.of(context).removeRoute(route);
  }

  @override
  Widget build(BuildContext context) => LabActionScaffold<LabRating>(
        title: context.l10n.labRatingTitle,
        lab: widget.lab,
        loaderKey: _loader,
        load: () =>
            widget.lab.client.loadRating(widget.lab.table, widget.lab.action),
        onLoaded: _fill,
        builder: _buildForm,
      );

  List<Widget> _buildForm(BuildContext context, LabRating rating) {
    final l10n = context.l10n;
    final canEdit = rating.canSubmit && !_isSending;
    return [
      XgCard(
        title: widget.lab.task.name,
        child: Column(
          children: [
            for (final item in rating.items)
              _StarRow(
                label: item.label,
                count: item.values.length,
                stars: _stars[item.field] ?? 0,
                onChanged: canEdit
                    ? (stars) => setState(
                          () => _stars = {..._stars, item.field: stars},
                        )
                    : null,
              ),
          ],
        ),
      ),
      XgCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _groupSize,
              enabled: canEdit,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(2),
              ],
              decoration: InputDecoration(labelText: l10n.labRatingGroupSize),
            ),
            const SizedBox(height: 16),
            Text(l10n.labRatingBook),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                for (final option in rating.bookOptions)
                  ChoiceChip(
                    label: Text(option.label),
                    selected: _book == option.value,
                    onSelected: canEdit
                        ? (_) => setState(() => _book = option.value)
                        : null,
                  ),
              ],
            ),
          ],
        ),
      ),
      XgCard(
        title: l10n.labRatingOptional,
        child: Column(
          children: [
            for (final text in rating.texts)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextField(
                  controller: _texts[text.field],
                  enabled: canEdit,
                  minLines: 2,
                  maxLines: 5,
                  decoration: InputDecoration(
                    labelText: text.label,
                    alignLabelWithHint: true,
                  ),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 4),
      if (rating.canSubmit)
        FilledButton(
          onPressed: canEdit ? () => _submit(rating) : null,
          child: Text(l10n.labRatingSubmit),
        )
      else
        Text(l10n.labRatingClosed, textAlign: TextAlign.center),
    ];
  }
}

/// A label with stars to tap; the stars go below when there is no room.
class _StarRow extends StatelessWidget {
  const _StarRow({
    required this.label,
    required this.count,
    required this.stars,
    required this.onChanged,
  });

  final String label;
  final int count;
  final int stars;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(label),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var star = 1; star <= count; star++)
                IconButton(
                  tooltip: '$label ${context.l10n.labStars(star)}',
                  constraints:
                      const BoxConstraints(minWidth: 36, minHeight: 44),
                  padding: EdgeInsets.zero,
                  isSelected: star <= stars,
                  color: star <= stars ? scheme.primary : scheme.outline,
                  icon: Icon(
                    star <= stars
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                  ),
                  onPressed:
                      onChanged == null ? null : () => onChanged!(star),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
