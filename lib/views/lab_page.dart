import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/lab_models.dart';
import '../models/site_option.dart';
import '../services/lab_client.dart';
import '../services/njust_session.dart';
import '../services/pan_download_service.dart';
import '../services/pdf_preview_service.dart';
import '../services/school_site_client.dart';
import '../widgets/school_site_widgets.dart';
import '../widgets/student_affairs_widgets.dart';
import 'lab_action_pages.dart';

/// Lab courses: schedule, grades and rooms to book.
class LabPage extends StatelessWidget {
  const LabPage({
    super.key,
    this.createClient = LabClient.new,
    this.downloads,
    this.createPreview,
  });

  /// Replaced in tests.
  final LabClient Function(NjustSession session) createClient;
  final PanDownloadService? downloads;
  final PdfPreviewService Function()? createPreview;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return ListenableBuilder(
      listenable: controller.loginViewModel,
      // Another account must not see what was loaded before.
      builder: (context, _) => _LabTabs(
        key: ValueKey(controller.loginViewModel.sessionEpoch),
        createClient: () => createClient(controller.session),
        downloads: downloads,
        createPreview: createPreview,
      ),
    );
  }
}

class _LabTabs extends StatefulWidget {
  const _LabTabs({
    super.key,
    required this.createClient,
    this.downloads,
    this.createPreview,
  });

  final LabClient Function() createClient;
  final PanDownloadService? downloads;
  final PdfPreviewService Function()? createPreview;

  @override
  State<_LabTabs> createState() => _LabTabsState();
}

class _LabTabsState extends State<_LabTabs> {
  late final LabClient _client = widget.createClient();

  /// The one the school shows first.
  String? _currentTerm;

  /// So that the agenda shows what the current term asks for.
  void _keepDeadlines(LabTable<LabTask> table) {
    final term = _currentTerm ??= table.term;
    if (table.term == term) {
      AppScope.of(context).agendaViewModel.saveLabTable(table);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SiteTabs(
      title: l10n.featureLabTitle,
      client: _client,
      tabs: [
        (
          label: l10n.labTasks,
          child: _LabTableView<LabTask>(
            load: _client.loadTasks,
            onLoaded: _keepDeadlines,
            emptyText: l10n.labNoTasks,
            summarize: (l10n, tasks) => l10n.labTaskSummary(
              tasks.length,
              tasks.where((task) => task.isDone).length,
              _hoursOf(tasks.map((task) => task.hours)),
            ),
            itemBuilder: (context, table, task, reload) => _TaskCard(
              task: task,
              onOpen: (action) async {
                final login = AppScope.of(context).loginViewModel;
                final epoch = login.sessionEpoch;
                await openLabAction(
                  context,
                  LabActionContext(
                    client: _client,
                    table: table,
                    task: task,
                    action: action,
                    downloads: widget.downloads,
                    createPreview: widget.createPreview,
                  ),
                );
                // Somebody else's sign-in starts a list of its own.
                if (login.sessionEpoch == epoch) reload();
              },
            ),
          ),
        ),
        (
          label: l10n.labGrades,
          child: _LabTableView<LabGrade>(
            load: _client.loadGrades,
            emptyText: l10n.labNoGrades,
            summarize: (l10n, grades) => l10n.labGradeSummary(
              grades.length,
              grades.where((grade) => grade.hasScore).length,
              _hoursOf(grades.map((grade) => grade.hours)),
            ),
            itemBuilder: (context, table, grade, reload) => _GradeCard(grade),
          ),
        ),
        (
          label: l10n.labRooms,
          child: XgLoader<SitePage<LabRoom>>(
            load: _client.loadRooms,
            loginHint: l10n.schoolSiteNeedsLogin,
            describeError: describeSiteError,
            builder: (context, first) => SitePagedList<LabRoom>(
              first: first,
              emptyText: l10n.labNoRooms,
              itemBuilder: (context, room) => _RoomCard(
                room: room,
                onOpen: () => openSchoolSite(
                  context,
                  _client,
                  uri: _client.roomsUri,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Chooses a term and a course and lists the rows for them.
class _LabTableView<T> extends StatefulWidget {
  const _LabTableView({
    required this.load,
    required this.itemBuilder,
    required this.emptyText,
    this.onLoaded,
    this.summarize,
  });

  final Future<LabTable<T>> Function({
    LabTable<T>? from,
    String? term,
    String? course,
  }) load;
  final Widget Function(
    BuildContext context,
    LabTable<T> table,
    T row,
    VoidCallback reload,
  ) itemBuilder;
  final String emptyText;
  final ValueChanged<LabTable<T>>? onLoaded;

  /// Counts the rows of a course in one line.
  final String Function(AppLocalizations l10n, List<T> rows)? summarize;

  @override
  State<_LabTableView<T>> createState() => _LabTableViewState<T>();
}

class _LabTableViewState<T> extends State<_LabTableView<T>> {
  final _loader = GlobalKey<XgLoaderState<LabTable<T>>>();

  /// The table on screen.
  LabTable<T>? _table;

  /// What the user just picked, until it has arrived.
  ({LabTable<T> from, String term, String? course})? _picked;

  Future<LabTable<T>> _load() {
    final picked = _picked;
    return widget.load(
      from: picked?.from,
      term: picked?.term ?? _table?.term,
      course: picked == null ? _table?.course : picked.course,
    );
  }

  Future<void> _pick({String? term, String? course}) async {
    final table = _table;
    if (table == null || _picked != null) return;
    setState(
      () => _picked = (from: table, term: term ?? table.term, course: course),
    );
    await _loader.currentState?.reload();
    if (mounted) setState(() => _picked = null);
  }

  @override
  Widget build(BuildContext context) => XgLoader<LabTable<T>>(
        key: _loader,
        load: _load,
        onLoaded: (table) {
          _table = table;
          widget.onLoaded?.call(table);
        },
        loginHint: context.l10n.schoolSiteNeedsLogin,
        describeError: describeSiteError,
        builder: _buildTable,
      );

  Widget _buildTable(BuildContext context, LabTable<T> table) {
    final l10n = context.l10n;
    final isBusy = _picked != null;
    final term = _picked?.term ?? table.term;
    final course = _picked == null ? table.course : _picked!.course;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SiteOptionButton(
            title: l10n.schoolSiteTerm,
            label: table.terms
                    .where((option) => option.value == term)
                    .firstOrNull
                    ?.label ??
                l10n.schoolSiteTerm,
            options: table.terms,
            selected: term,
            onSelected: isBusy ? null : (value) => _pick(term: value),
          ),
        ),
        if (table.courses.isNotEmpty)
          _CourseRow(
            courses: table.courses,
            selected: course,
            onSelected: isBusy ? null : (value) => _pick(course: value),
          ),
        if (widget.summarize?.call(l10n, table.rows) case final summary?
            when table.rows.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(summary, style: _mutedStyle(context)),
          ),
        const SizedBox(height: 8),
        SizedBox(
          height: 4,
          child: isBusy ? const LinearProgressIndicator() : null,
        ),
        const SizedBox(height: 4),
        if (table.courses.isEmpty)
          SiteEmptyText(l10n.labNoCourses)
        else if (table.rows.isEmpty)
          SiteEmptyText(widget.emptyText)
        else
          for (final row in table.rows)
            widget.itemBuilder(
              context,
              table,
              row,
              () => _loader.currentState?.reload(),
            ),
      ],
    );
  }
}

/// The courses of a term side by side, the chosen one in view.
class _CourseRow extends StatefulWidget {
  const _CourseRow({
    required this.courses,
    required this.selected,
    required this.onSelected,
  });

  final List<SiteOption> courses;
  final String? selected;
  final ValueChanged<String>? onSelected;

  @override
  State<_CourseRow> createState() => _CourseRowState();
}

class _CourseRowState extends State<_CourseRow> {
  final _scroll = ScrollController();
  final _chosen = GlobalKey();

  @override
  void initState() {
    super.initState();
    _showChosen();
  }

  @override
  void didUpdateWidget(_CourseRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) _showChosen();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _showChosen() => WidgetsBinding.instance.addPostFrameCallback((_) {
        final chip = _chosen.currentContext?.findRenderObject();
        if (!mounted || chip == null || !_scroll.hasClients) return;
        // Only this row; the page stays where it is.
        _scroll.position.ensureVisible(
          chip,
          alignment: 0.5,
          duration: const Duration(milliseconds: 200),
        );
      });

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        // Chips run on to the edge of the screen.
        clipBehavior: Clip.none,
        child: Row(
          spacing: 8,
          children: [
            for (final option in widget.courses)
              ChoiceChip(
                key: option.value == widget.selected ? _chosen : null,
                label: Text(labCourseName(option.label)),
                showCheckmark: false,
                selected: option.value == widget.selected,
                onSelected: widget.onSelected == null
                    ? null
                    : (_) {
                        if (option.value != widget.selected) {
                          widget.onSelected!(option.value);
                        }
                      },
              ),
          ],
        ),
      );
}

String _hoursOf(Iterable<String> hours) {
  final total =
      hours.fold<double>(0, (sum, text) => sum + (double.tryParse(text) ?? 0));
  return total == total.roundToDouble() ? '${total.round()}' : '$total';
}

TextStyle? _mutedStyle(BuildContext context) {
  final theme = Theme.of(context);
  return theme.textTheme.bodyMedium
      ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
}

String _join(List<String> parts) =>
    parts.where((text) => text.isNotEmpty).join(' · ');

class _CardHead extends StatelessWidget {
  const _CardHead(this.name, {this.tag = '', this.color});

  final String name;
  final String tag;
  final Color? color;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              name,
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          if (tag.isNotEmpty) ...[
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: XgTag(tag, color: color),
            ),
          ],
        ],
      );
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({required this.task, required this.onOpen});

  final LabTask task;
  final ValueChanged<LabAction> onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final muted = _mutedStyle(context);
    final where = _join([
      task.place,
      task.teacher,
      if (task.hours.isNotEmpty) l10n.labHours(task.hours),
    ]);
    final due = _join([
      if (task.previewDue.isNotEmpty) l10n.labPreviewDue(task.previewDue),
      if (task.reportDue.isNotEmpty) l10n.labReportDue(task.reportDue),
    ]);
    return XgCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHead(
            task.name,
            tag: task.state,
            color: task.isDone ? scheme.primary : scheme.tertiary,
          ),
          const SizedBox(height: 4),
          if (task.time.isNotEmpty) Text(task.time),
          if (where.isNotEmpty) Text(where, style: muted),
          if (due.isNotEmpty)
            Text(
              due,
              style: task.isDone ? muted : TextStyle(color: scheme.error),
            ),
          if (task.actions.isNotEmpty) ...[
            const SizedBox(height: 12),
            _ActionButtons(actions: task.actions, onOpen: onOpen),
          ],
        ],
      ),
    );
  }
}

/// Buttons of the same width, four to a row, so they line up between cards.
class _ActionButtons extends StatelessWidget {
  const _ActionButtons({required this.actions, required this.onOpen});

  final List<LabAction> actions;
  final ValueChanged<LabAction> onOpen;

  static const _perRow = 4;
  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) => Wrap(
          spacing: _gap,
          runSpacing: _gap,
          children: [
            for (final action in actions)
              SizedBox(
                width: ((constraints.maxWidth - _gap * (_perRow - 1)) / _perRow)
                    .floorToDouble(),
                child: FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: const Size(0, 40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => onOpen(action),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(action.label, maxLines: 1),
                  ),
                ),
              ),
          ],
        ),
      );
}

class _GradeCard extends StatelessWidget {
  const _GradeCard(this.grade);

  final LabGrade grade;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return XgCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHead(
            grade.name,
            tag: grade.score,
            color: grade.hasScore ? scheme.primary : scheme.outline,
          ),
          const SizedBox(height: 4),
          Text(
            _join([
              grade.kind,
              if (grade.hours.isNotEmpty) context.l10n.labHours(grade.hours),
              grade.teacher,
            ]),
            style: _mutedStyle(context),
          ),
        ],
      ),
    );
  }
}

class _RoomCard extends StatelessWidget {
  const _RoomCard({required this.room, required this.onOpen});

  final LabRoom room;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final muted = _mutedStyle(context);
    return XgCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHead(
            room.name,
            tag: room.isOpen ? l10n.labBookable : room.state,
            color: room.isOpen ? scheme.primary : scheme.outline,
          ),
          const SizedBox(height: 4),
          Text(_join([room.lab, room.devices]), style: muted),
          if (room.until.isNotEmpty)
            Text(l10n.labUntil(room.until), style: muted),
          if (room.isOpen)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onOpen,
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: Text(l10n.labBook),
              ),
            ),
        ],
      ),
    );
  }
}
