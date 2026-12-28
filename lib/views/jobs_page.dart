import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../data/schedule_time_format.dart';
import '../l10n/l10n.dart';
import '../models/agenda_models.dart';
import '../models/job_event.dart';
import '../services/campus_balance_service.dart';
import '../services/job_events_service.dart';
import '../services/njust_session.dart';
import '../services/pan_download_service.dart';
import '../widgets/agenda_task_sheet.dart';
import '../widgets/school_site_widgets.dart';
import '../widgets/student_affairs_widgets.dart';
import 'public_site_page.dart';

/// Job fairs and talks at the school; openings and notices are on its site.
class JobsPage extends StatelessWidget {
  const JobsPage({super.key, this.createService = _createService});

  /// Replaced in tests.
  final JobEventsService Function(NjustSession session) createService;

  static JobEventsService _createService(NjustSession session) =>
      JobEventsService(CampusBalanceService(session));

  /// Opens this page, or the site where the app cannot read the list.
  static Future<void> open(BuildContext context) => PanDownloadService.isSupported
      ? Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const JobsPage()),
        )
      : PublicSitePage.openJobs(context);

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return ListenableBuilder(
      listenable: controller.loginViewModel,
      builder: (context, _) => _JobsView(
        key: ValueKey(controller.loginViewModel.sessionEpoch),
        createService: () => createService(controller.session),
      ),
    );
  }
}

class _JobsView extends StatefulWidget {
  const _JobsView({super.key, required this.createService});

  final JobEventsService Function() createService;

  @override
  State<_JobsView> createState() => _JobsViewState();
}

class _JobsViewState extends State<_JobsView> {
  late final JobEventsService _service = widget.createService();
  final _search = TextEditingController();
  JobEventKind _kind = JobEventKind.fair;
  String _keyword = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _submitSearch(String text) => setState(() => _keyword = text.trim());

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return XgScaffold(
      title: l10n.featureJobsTitle,
      actions: [
        TextButton(
          onPressed: () => PublicSitePage.openJobs(context),
          child: Text(l10n.jobsOnSite),
        ),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<JobEventKind>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: JobEventKind.fair,
                    label: Text(l10n.jobsFairs),
                  ),
                  ButtonSegment(
                    value: JobEventKind.talk,
                    label: Text(l10n.jobsTalks),
                  ),
                ],
                selected: {_kind},
                onSelectionChanged: (selection) =>
                    setState(() => _kind = selection.first),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              key: const ValueKey('jobs_search'),
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: _submitSearch,
              decoration: InputDecoration(
                isDense: true,
                hintText: l10n.jobsSearchHint,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _keyword.isEmpty
                    ? null
                    : IconButton(
                        tooltip: MaterialLocalizations.of(context)
                            .clearButtonTooltip,
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _search.clear();
                          _submitSearch('');
                        },
                      ),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          Expanded(
            child: XgLoader<JobEventList>(
              key: ValueKey((_kind, _keyword)),
              describeError: describeSiteError,
              loginHint: l10n.jobsNeedsLogin,
              onError: TextButton(
                onPressed: () => PublicSitePage.openJobs(context),
                child: Text(l10n.schoolSiteOpenSite),
              ),
              load: () => _service.load(_kind, keyword: _keyword),
              builder: (context, list) => SitePagedList<JobEvent>(
                first: list.page,
                emptyText: l10n.jobsNone,
                header: list.total == 0
                    ? null
                    : Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          l10n.jobsTotal(list.total),
                          textAlign: TextAlign.end,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                itemBuilder: (context, event) => _JobEventCard(event),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _JobEventCard extends StatelessWidget {
  const _JobEventCard(this.event);

  final JobEvent event;

  Future<void> _addToAgenda(BuildContext context) {
    final id = 'job_${event.kind.name}_${event.id}';
    // Added before: change that one.
    final known = AppScope.of(context)
        .agendaViewModel
        .tasks
        .where((task) => task.id == id)
        .firstOrNull;
    return AgendaTaskSheet.show(
      context,
      isNew: known == null,
      task: known ??
          AgendaTask(
            id: id,
            title: event.title,
            due: event.startsAt,
            hasTime: event.startMinutes != null,
            note: event.place,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final days = DateUtils.dateOnly(event.date)
        .difference(DateUtils.dateOnly(ScheduleTimeFormat.nowBeijing()))
        .inDays;
    final muted = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return XgCard(
      onTap: () => PublicSitePage.openJobEvent(context, event),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              XgTag(
                days < 0
                    ? l10n.jobsOver
                    : days == 0
                        ? l10n.jobsToday
                        : l10n.jobsInDays(days),
                color: days < 0
                    ? theme.colorScheme.outline
                    : theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  [
                    MaterialLocalizations.of(context)
                        .formatShortDate(event.date),
                    event.timeText,
                  ].where((text) => text.isNotEmpty).join(' · '),
                  style: muted,
                ),
              ),
              if (days >= 0)
                IconButton(
                  tooltip: l10n.jobsAddToAgenda,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.event_available_outlined),
                  onPressed: () => _addToAgenda(context),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            event.title,
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          if (event.place.isNotEmpty) Text(event.place, style: muted),
          if (event.contact.isNotEmpty)
            Text(l10n.jobsContact(event.contact), style: muted),
        ],
      ),
    );
  }
}
