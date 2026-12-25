import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/student_affairs_models.dart';
import '../repositories/feature_search_repository.dart';
import '../services/student_affairs_client.dart';
import '../services/student_affairs_service.dart';
import '../utils/open_external_link.dart';
import '../widgets/student_affairs_widgets.dart';
import 'student_affairs_page.dart';
import 'student_leave_page.dart';
import 'student_notice_pages.dart';

/// Opens an address from the student affairs system: in the app's own page
/// where there is one, else in the school's mobile page.
Future<void> openXgFunction(
  BuildContext context,
  StudentAffairsClient client, {
  required String title,
  required String url,
}) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  if (uri.hasScheme) {
    if (uri.isScheme('https') || uri.isScheme('http')) {
      await openExternalLink(context, uri);
    }
    return;
  }
  if (!url.startsWith('/') || url.startsWith('//')) return;
  await Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => url == '/leave'
          ? StudentLeavePage(client: client)
          : StudentAffairsPage(client: client, path: url, title: title),
    ),
  );
}

void _openDesktopSite(BuildContext context) => Navigator.push(
  context,
  MaterialPageRoute<void>(builder: (_) => const StudentAffairsPage()),
);

/// The first page of the student affairs system, drawn by the app.
class StudentAffairsHomePage extends StatefulWidget {
  const StudentAffairsHomePage({super.key, this.client});

  /// Replaced in tests.
  final StudentAffairsClient? client;

  @override
  State<StudentAffairsHomePage> createState() => _StudentAffairsHomePageState();
}

class _StudentAffairsHomePageState extends State<StudentAffairsHomePage> {
  static const _maxFavorites = 8;

  final _loader = GlobalKey<XgLoaderState<XgHome>>();
  final _search = TextEditingController();
  StudentAffairsClient? _client;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _client ??=
        widget.client ?? StudentAffairsClient(AppScope.of(context).session);
  }

  @override
  void dispose() {
    _client?.close();
    _search.dispose();
    super.dispose();
  }

  Future<XgHome> _load(StudentAffairsClient client) async {
    final studentId = AppScope.of(context).loginViewModel.lastStudentId;
    final home = await client.loadHome();
    // The search on the tools page finds these without opening this page.
    unawaited(
      const FeatureSearchRepository().saveXgFunctions(studentId, home.groups),
    );
    return home;
  }

  Future<void> _open(String title, String url) async {
    // Otherwise the keyboard comes back with this page.
    FocusScope.of(context).unfocus();
    await openXgFunction(context, _client!, title: title, url: url);
    // To-dos may have been dealt with meanwhile.
    if (mounted) unawaited(_loader.currentState?.reload());
  }

  Future<void> _push(Widget page) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => page),
    );
    if (mounted) unawaited(_loader.currentState?.reload());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final client = _client!;
    final query = _search.text.trim();
    return PopScope(
      canPop: query.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _clearSearch();
      },
      child: XgScaffold(
        title: l10n.featureXgTitle,
        actions: [
          PopupMenuButton<VoidCallback>(
            tooltip: l10n.xgMore,
            onSelected: (action) => action(),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: () => _openDesktopSite(context),
                child: Text(l10n.xgDesktopSite),
              ),
              PopupMenuItem(
                value: () =>
                    openExternalLink(context, StudentAffairsService.entryUri),
                child: Text(l10n.panOpenInBrowser),
              ),
            ],
          ),
        ],
        body: XgLoader<XgHome>(
          key: _loader,
          client: client,
          load: () => _load(client),
          onError: TextButton(
            onPressed: () => _openDesktopSite(context),
            child: Text(l10n.xgDesktopSite),
          ),
          builder: (context, home) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              _buildSearch(),
              if (query.isEmpty) ...[
                _buildTodos(home.todos),
                _buildFavorites(home),
                _buildNotices(home.notices),
              ] else
                ..._buildMatches(home.groups, query),
            ],
          ),
        ),
      ),
    );
  }

  void _clearSearch() => setState(_search.clear);

  Widget _buildSearch() {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        key: const ValueKey('xg_search'),
        controller: _search,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: l10n.xgSearchFunctions,
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: _search.text.isEmpty
              ? null
              : IconButton(
                  tooltip: l10n.panClose,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: _clearSearch,
                ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  List<Widget> _buildMatches(List<XgFunctionGroup> groups, String query) {
    final cards = [
      for (final group in groups)
        if ([
              for (final function in group.functions)
                if (function.name.toLowerCase().contains(query.toLowerCase()))
                  function,
            ]
            case final functions when functions.isNotEmpty)
          _FunctionGroupCard(
            name: group.name,
            functions: functions,
            onOpen: (function) => _open(function.name, function.url),
          ),
    ];
    if (cards.isNotEmpty) return cards;
    return [
      Padding(
        padding: const EdgeInsets.all(24),
        child: Text(context.l10n.xgNoFunctions, textAlign: TextAlign.center),
      ),
    ];
  }

  Widget _buildTodos(List<XgTodo>? todos) {
    final l10n = context.l10n;
    return XgCard(
      title: l10n.xgTodos,
      child: todos == null || todos.isEmpty
          ? _hint(todos == null ? l10n.xgPartFailed : l10n.xgNoTodos)
          : Column(
              children: [
                for (final todo in todos)
                  _row(
                    onTap: () => _open(todo.title, todo.url),
                    children: [
                      Expanded(child: Text(todo.title)),
                      const SizedBox(width: 8),
                      if (todo.count > 0) XgTag(l10n.xgTodoCount(todo.count)),
                    ],
                  ),
              ],
            ),
    );
  }

  Widget _buildFavorites(XgHome home) {
    final l10n = context.l10n;
    final source = home.favorites.isNotEmpty
        ? home.favorites
        : [for (final group in home.groups) ...group.functions];
    final shown = source.take(_maxFavorites);
    return XgCard(
      title: l10n.xgFavorites,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = (constraints.maxWidth / 100).floor().clamp(3, 6);
          final width = constraints.maxWidth / columns;
          return Wrap(
            children: [
              for (final function in shown)
                _FunctionTile(
                  width: width,
                  icon: xgFunctionIcon(function.url),
                  name: function.name,
                  onTap: () => _open(function.name, function.url),
                ),
              _FunctionTile(
                key: const ValueKey('xg_all_functions'),
                width: width,
                icon: Icons.apps_rounded,
                name: l10n.xgAll,
                onTap: () => _push(
                  StudentFunctionsPage(client: _client!, groups: home.groups),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildNotices(List<XgNotice>? notices) {
    final l10n = context.l10n;
    return XgCard(
      title: l10n.xgNotices,
      child: notices == null || notices.isEmpty
          ? _hint(notices == null ? l10n.xgPartFailed : l10n.xgNoNotices)
          : Column(
              children: [
                for (final notice in notices)
                  XgNoticeRow(
                    notice: notice,
                    onTap: () => _push(
                      StudentNoticePage(client: _client!, notice: notice),
                    ),
                  ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    key: const ValueKey('xg_all_notices'),
                    onPressed: () =>
                        _push(StudentNoticesPage(client: _client!)),
                    child: Text(l10n.xgAll),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _hint(String text) => Text(
    text,
    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
  );
}

Widget _row({required VoidCallback onTap, required List<Widget> children}) =>
    InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(children: children),
      ),
    );

class _FunctionTile extends StatelessWidget {
  const _FunctionTile({
    super.key,
    required this.width,
    required this.icon,
    required this.name,
    required this.onTap,
  });

  final double width;
  final IconData icon;
  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: width,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
          child: Column(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: scheme.primary.withValues(alpha: 0.14),
                foregroundColor: scheme.primary,
                child: Icon(icon, size: 22),
              ),
              const SizedBox(height: 6),
              Text(
                name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Everything the system offers, grouped the way the school does.
class StudentFunctionsPage extends StatelessWidget {
  const StudentFunctionsPage({
    super.key,
    required this.client,
    required this.groups,
  });

  final StudentAffairsClient client;
  final List<XgFunctionGroup> groups;

  @override
  Widget build(BuildContext context) => XgScaffold(
    title: context.l10n.xgAllFunctions,
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        for (final group in groups)
          _FunctionGroupCard(
            name: group.name,
            functions: group.functions,
            onOpen: (function) => openXgFunction(
              context,
              client,
              title: function.name,
              url: function.url,
            ),
          ),
      ],
    ),
  );
}

class _FunctionGroupCard extends StatelessWidget {
  const _FunctionGroupCard({
    required this.name,
    required this.functions,
    required this.onOpen,
  });

  final String name;
  final List<XgFunction> functions;
  final void Function(XgFunction function) onOpen;

  @override
  Widget build(BuildContext context) => XgCard(
    title: name,
    child: Column(
      children: [
        for (final function in functions)
          _row(
            onTap: () => onOpen(function),
            children: [
              Icon(
                xgFunctionIcon(function.url),
                size: 22,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(function.name)),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
      ],
    ),
  );
}

/// The icon for a function, chosen by its address.
IconData xgFunctionIcon(String url) => switch (Uri.tryParse(url)
    ?.pathSegments
    .firstOrNull) {
  'leave' => Icons.event_available_rounded,
  'student' => Icons.badge_rounded,
  'award' => Icons.workspace_premium_rounded,
  'appraising' => Icons.military_tech_rounded,
  'comprehensive' => Icons.insights_rounded,
  'mentalHealthy' => Icons.favorite_rounded,
  'academicYearRegister' => Icons.how_to_reg_rounded,
  'archivesManage' => Icons.folder_shared_rounded,
  'courseSchedule' => Icons.menu_book_rounded,
  'enrollmentCertificate' => Icons.description_rounded,
  'stuCardHandle' => Icons.credit_card_rounded,
  'wagesTeacherIndex' => Icons.work_rounded,
  'loanAid' => Icons.account_balance_rounded,
  'Subsidy' || 'tuitionWaiver' => Icons.savings_rounded,
  'difficultStudent' || 'specialStudent' => Icons.volunteer_activism_rounded,
  'militaryService' || 'retiredStudent' => Icons.shield_rounded,
  'holiday' => Icons.luggage_rounded,
  'holidayStay' || 'extern' => Icons.night_shelter_rounded,
  'violation' => Icons.gavel_rounded,
  'studentChange' => Icons.swap_horiz_rounded,
  'pioneerPlan' => Icons.rocket_launch_rounded,
  'studyGuide' || 'counselorAssessment' => Icons.school_rounded,
  'activityManagement' => Icons.celebration_rounded,
  'infomationCollecting' => Icons.fact_check_rounded,
  _ => Icons.widgets_rounded,
};
