import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../models/course_selection.dart';
import '../services/course_selection_service.dart';
import '../services/njust_session.dart';
import '../widgets/school_site_widgets.dart';
import '../widgets/student_affairs_widgets.dart';

/// The classes of one round, to select and drop by hand. Every request needs
/// a confirmation and is sent once.
class CourseSelectionCoursesPage extends StatefulWidget {
  const CourseSelectionCoursesPage({
    super.key,
    required this.service,
    required this.round,
    required this.entry,
  });

  final CourseSelectionService service;
  final SelectionRound round;
  final SelectionEntry entry;

  @override
  State<CourseSelectionCoursesPage> createState() =>
      _CourseSelectionCoursesPageState();
}

class _CourseSelectionCoursesPageState
    extends State<CourseSelectionCoursesPage> {
  final _loader = GlobalKey<XgLoaderState<SelectionCourses>>();
  final _search = TextEditingController();
  bool _showsSelected = false;
  bool _hidesConflicts = false;
  bool _isSending = false;

  /// Set once something was sent, until the lists are read again: what is
  /// shown may be out of date and must not be acted on.
  bool _isStale = false;
  SelectionCourses? _latest;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _describe(BuildContext context, Object error) => switch (error) {
        FormatException(:final message) => message,
        TimeoutException() => context.l10n.selectionBusy,
        _ => describeSiteError(context, error),
      };

  Future<bool> _confirm(SelectionClass item, {required bool isDrop}) async {
    final l10n = context.l10n;
    final conflicts = isDrop ? const <SelectionClass>[] : _conflicts(item);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final scheme = Theme.of(context).colorScheme;
        final warning = TextStyle(color: scheme.error);
        return AlertDialog(
          scrollable: true,
          title: Text(isDrop ? l10n.selectionDropAsk : l10n.selectionSelectAsk),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Text(
                item.name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(item.teacher),
              for (final meeting in item.meetings) Text(meeting),
              if (item.place.isNotEmpty) Text(item.place),
              if (conflicts.isNotEmpty)
                Text(l10n.selectionConflict(_names(conflicts)), style: warning),
              if (!isDrop && item.hasUnreadableTime)
                Text(l10n.selectionTimeUnknown, style: warning),
              if (!isDrop && _hasSameCourse(item))
                Text(l10n.selectionSameCourse, style: warning),
              if (isDrop) Text(l10n.selectionDropWarning, style: warning),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.panCancel),
            ),
            FilledButton(
              key: const ValueKey('selection_confirm_btn'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(isDrop ? l10n.selectionDrop : l10n.selectionSelect),
            ),
          ],
        );
      },
    );
    return confirmed ?? false;
  }

  Future<void> _act(SelectionClass item, {required bool isDrop}) async {
    if (_isSending || _isStale) return;
    if (!await _confirm(item, isDrop: isDrop) || !mounted) return;
    final l10n = context.l10n;
    setState(() {
      _isSending = true;
      _isStale = true;
    });

    SelectionReply? reply;
    String? problem;
    try {
      reply = isDrop
          ? await widget.service.drop(widget.entry, item)
          : await widget.service.select(widget.entry, item);
    } on SelectionOutcomeUnknown {
      // Settled below by what JWC lists now.
    } on IdsLoginException {
      problem = l10n.selectionNotSent;
    }
    if (!mounted) return;
    // Lists read while it was under way do not count.
    setState(() => _isStale = true);
    final reading = _loader.currentState?.reload();
    // JWC is slow: only wait for the lists when they have to tell the result.
    if (reply == null && problem == null) await reading;
    if (!mounted) return;

    // Null if the lists could not be read again.
    final isListed = _isStale
        ? null
        : _latest?.selected.any((other) => other.id == item.id);
    final outcome = switch (reply) {
      SelectionReply(:final message) when message.isNotEmpty => message,
      SelectionReply(isDone: true) =>
        isDrop ? l10n.selectionDropped : l10n.selectionSelected,
      SelectionReply() => l10n.selectionRefused,
      null when problem != null => problem,
      null => switch (isListed) {
          null => l10n.selectionUnknown,
          true => l10n.selectionUnknownListed,
          false => l10n.selectionUnknownNotListed,
        },
    };
    unawaited(
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(item.name),
          content: Text(outcome),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(MaterialLocalizations.of(context).okButtonLabel),
            ),
          ],
        ),
      ),
    );
    await reading;
    if (mounted) setState(() => _isSending = false);
  }

  List<SelectionClass> _conflicts(SelectionClass item) => [
        for (final other in _latest?.selected ?? const <SelectionClass>[])
          if (item.conflictsWith(other)) other,
      ];

  bool _hasSameCourse(SelectionClass item) =>
      _latest?.selected.any((other) => other.code == item.code) ?? false;

  static String _names(List<SelectionClass> items) =>
      items.map((item) => item.name).toSet().join('、');

  List<SelectionClass> _visible(SelectionCourses courses) {
    if (_showsSelected) return courses.selected;
    final query = _search.text.trim().toLowerCase();
    return [
      for (final item in courses.offered)
        if ([item.name, item.teacher, item.department, item.code]
                .any((text) => text.toLowerCase().contains(query)) &&
            !(_hidesConflicts && _conflicts(item).isNotEmpty))
          item,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final round = widget.round;
    return PopScope(
      canPop: !_isSending,
      child: XgScaffold(
        title: round.stageType.isEmpty ? l10n.selectionTitle : round.stageType,
        actions: [
          IconButton(
            tooltip: l10n.evalRefresh,
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _isSending ? null : () => _loader.currentState?.reload(),
          ),
        ],
        body: Column(
          children: [
            if (_isSending) ...[
              const LinearProgressIndicator(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(l10n.selectionSending, textAlign: TextAlign.center),
              ),
            ],
            Expanded(
              child: XgLoader<SelectionCourses>(
                key: _loader,
                load: () => widget.service.fetchCourses(widget.entry),
                loginHint: l10n.selectionNeedsLogin,
                loadingHint: l10n.selectionSlow,
                describeError: _describe,
                isPublic: widget.service is DemoCourseSelectionService,
                onLoaded: (courses) => setState(() {
                  _latest = courses;
                  _isStale = false;
                }),
                builder: _buildCourses,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCourses(BuildContext context, SelectionCourses courses) {
    final visible = _visible(courses);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: visible.length + 2,
      itemBuilder: (context, index) {
        if (index == 0) return _buildHeader(context, courses, visible.length);
        if (index <= visible.length) {
          return _buildClass(context, visible[index - 1]);
        }
        return visible.isEmpty
            ? SiteEmptyText(_emptyText(context, courses))
            : const SizedBox.shrink();
      },
    );
  }

  String _emptyText(BuildContext context, SelectionCourses courses) {
    final l10n = context.l10n;
    if (_showsSelected) return l10n.selectionNoneSelected;
    return courses.offered.isEmpty
        ? l10n.selectionNoneOffered
        : l10n.selectionNoMatch;
  }

  Widget _buildHeader(
    BuildContext context,
    SelectionCourses courses,
    int count,
  ) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          if (_isStale && !_isSending)
            Text(
              l10n.selectionStale,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: false,
                  label: Text(l10n.selectionTabOffered(courses.offered.length)),
                ),
                ButtonSegment(
                  value: true,
                  label: Text(l10n.selectionTabMine(courses.selected.length)),
                ),
              ],
              selected: {_showsSelected},
              onSelectionChanged: (value) =>
                  setState(() => _showsSelected = value.first),
            ),
          ),
          if (_showsSelected)
            Text(
              l10n.selectionCredits(_format(courses.selectedCredits)),
              style: small,
            )
          else ...[
            TextField(
              key: const ValueKey('selection_search'),
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                isDense: true,
                hintText: l10n.selectionSearchHint,
                prefixIcon: const Icon(Icons.search_rounded),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            Wrap(
              spacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilterChip(
                  key: const ValueKey('selection_no_conflict'),
                  label: Text(l10n.selectionNoConflict),
                  selected: _hidesConflicts,
                  onSelected: (value) =>
                      setState(() => _hidesConflicts = value),
                ),
                Text(l10n.selectionCount(count), style: small),
              ],
            ),
          ],
          Text(
            l10n.selectionPeriod(widget.round.startText, widget.round.endText),
            style: small,
          ),
        ],
      ),
    );
  }

  static String _format(double credits) => credits == credits.roundToDouble()
      ? credits.toStringAsFixed(0)
      : '$credits';

  Widget _buildClass(BuildContext context, SelectionClass item) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final conflicts =
        _showsSelected ? const <SelectionClass>[] : _conflicts(item);
    final facts = [
      item.teacher,
      if (item.credits.isNotEmpty) l10n.selectionCreditOf(item.credits),
      item.nature,
      item.stage,
      item.group,
    ].where((text) => text.isNotEmpty).join(' · ');
    return XgCard(
      key: ValueKey('selection_${item.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Text(
            item.name,
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          Text(facts),
          for (final meeting in item.meetings) Text(meeting),
          if (item.place.isNotEmpty) Text(item.place),
          if (item.remark.isNotEmpty)
            Text(
              item.remark,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          if (conflicts.isNotEmpty)
            XgTag(
              l10n.selectionConflict(_names(conflicts)),
              color: scheme.error,
            ),
          if (!_showsSelected && item.hasUnreadableTime)
            XgTag(l10n.selectionTimeUnknown, color: scheme.error),
          if (!_showsSelected && _hasSameCourse(item))
            XgTag(l10n.selectionSameCourse, color: scheme.tertiary),
          Row(
            children: [
              Expanded(
                child: item.remaining.isEmpty
                    ? const SizedBox.shrink()
                    : Text(
                        l10n.selectionRemaining(item.remaining),
                        style: TextStyle(
                          color: item.remaining == '0'
                              ? scheme.error
                              : scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
              _buildAction(context, item),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAction(BuildContext context, SelectionClass item) {
    final l10n = context.l10n;
    final isDrop = _showsSelected;
    if (!item.canAct) {
      return Text(
        isDrop ? l10n.selectionCannotDrop : l10n.selectionCannotSelect,
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      );
    }
    final onPressed =
        _isSending || _isStale ? null : () => _act(item, isDrop: isDrop);
    return isDrop
        ? OutlinedButton(onPressed: onPressed, child: Text(l10n.selectionDrop))
        : FilledButton.tonal(
            onPressed: onPressed,
            child: Text(l10n.selectionSelect),
          );
  }
}
