import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../models/degree_plan.dart';
import 'student_affairs_widgets.dart';

/// Credits without needless zeros: 90.1, 148, 0.25.
String formatCredits(double credits) =>
    credits.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');

/// The courses of the plan, in groups that open when tapped. A sliver.
class DegreePlanCourses extends StatefulWidget {
  const DegreePlanCourses({super.key, required this.entries});

  final List<PlanEntry> entries;

  @override
  State<DegreePlanCourses> createState() => _DegreePlanCoursesState();
}

class _DegreePlanCoursesState extends State<DegreePlanCourses> {
  final _search = TextEditingController();
  final _open = <String>{};
  bool _isByNature = false;

  /// Null shows all.
  PlanStatus? _status;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(PlanEntry entry) {
    if (_status != null && entry.status != _status) return false;
    final query = _search.text.trim().toLowerCase();
    return query.isEmpty ||
        entry.course.name.toLowerCase().contains(query) ||
        entry.course.code.toLowerCase().contains(query);
  }

  String _groupOf(PlanEntry entry) =>
      _isByNature ? entry.course.nature : entry.course.term;

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<PlanEntry>>{};
    for (final entry in widget.entries.where(_matches)) {
      groups.putIfAbsent(_groupOf(entry), () => []).add(entry);
    }
    // What was looked for should be seen at once.
    final isFiltered = _status != null || _search.text.trim().isNotEmpty;
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverList.list(
        children: [
          _buildFilters(context),
          if (groups.isEmpty) XgCard(child: Text(context.l10n.planNoMatch)),
          for (final MapEntry(key: name, value: entries) in groups.entries)
            _Group(
              key: ValueKey('plan_group_$name'),
              name: name.isEmpty ? context.l10n.planUnclassified : name,
              entries: entries,
              isOpen: isFiltered || _open.contains(name),
              onTap: isFiltered
                  ? null
                  : () => setState(
                        () => _open.contains(name)
                            ? _open.remove(name)
                            : _open.add(name),
                      ),
            ),
        ],
      ),
    );
  }

  Widget _buildFilters(BuildContext context) {
    final l10n = context.l10n;
    return XgCard(
      title: l10n.planCourses,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const ValueKey('plan_search'),
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: l10n.planSearchHint,
              prefixIcon: const Icon(Icons.search_rounded),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final (isByNature, label) in [
                (false, l10n.planByTerm),
                (true, l10n.planByNature),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: _isByNature == isByNature,
                  onSelected: (_) => setState(() => _isByNature = isByNature),
                ),
            ],
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final status in PlanStatus.values)
                FilterChip(
                  label: Text(_statusText(l10n, status)),
                  selected: _status == status,
                  onSelected: (selected) =>
                      setState(() => _status = selected ? status : null),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

String _statusText(AppLocalizations l10n, PlanStatus status) =>
    switch (status) {
      PlanStatus.passed => l10n.planPassed,
      PlanStatus.current => l10n.planCurrent,
      PlanStatus.failed => l10n.planFailedStatus,
      PlanStatus.open => l10n.planOpen,
    };

class _Group extends StatelessWidget {
  const _Group({
    super.key,
    required this.name,
    required this.entries,
    required this.isOpen,
    required this.onTap,
  });

  final String name;
  final List<PlanEntry> entries;
  final bool isOpen;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final all = PlanTally.of([for (final e in entries) e.course.credits]);
    final passed = PlanTally.of([
      for (final e in entries)
        if (e.status == PlanStatus.passed) e.course.credits,
    ]);
    return XgCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      l10n.planTally(
                        passed.count,
                        all.count,
                        formatCredits(passed.credits),
                        formatCredits(all.credits),
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                Icon(
                  isOpen
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                ),
            ],
          ),
          if (isOpen)
            for (final entry in entries) _Course(entry: entry),
        ],
      ),
    );
  }
}

class _Course extends StatelessWidget {
  const _Course({required this.entry});

  final PlanEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final course = entry.course;
    // Nobody has to take all electives.
    final isOptional = entry.status == PlanStatus.open &&
        course.kind != PlanKind.required;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(course.name),
                const SizedBox(height: 2),
                Text(
                  [
                    course.nature.isEmpty ? l10n.planUnclassified : course.nature,
                    if (course.attribute.isNotEmpty) course.attribute,
                    l10n.planCredits(formatCredits(course.credits)),
                    course.code,
                  ].join(' · '),
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          XgTag(
            isOptional ? l10n.planOptional : _statusText(l10n, entry.status),
            color: switch (entry.status) {
              PlanStatus.passed => scheme.primary,
              PlanStatus.current => scheme.secondary,
              PlanStatus.failed => scheme.error,
              PlanStatus.open => scheme.outline,
            },
          ),
        ],
      ),
    );
  }
}
