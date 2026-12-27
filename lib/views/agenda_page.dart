import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../data/schedule_time_format.dart';
import '../l10n/l10n.dart';
import '../models/agenda.dart';
import '../models/agenda_models.dart';
import '../services/lab_client.dart';
import '../services/njust_session.dart';
import '../services/pan_download_service.dart';
import '../utils/live_clock.dart';
import '../widgets/agenda_entry_tile.dart';
import '../widgets/agenda_month_grid.dart';
import '../widgets/agenda_quick_add.dart';
import '../widgets/school_site_widgets.dart';
import '../widgets/student_affairs_widgets.dart';

enum _AgendaView { day, week, month }

/// Tasks, course to-dos, exams and lab deadlines by day, week or month.
class AgendaPage extends StatefulWidget {
  const AgendaPage({super.key, this.createLabClient = LabClient.new});

  /// Replaced in tests.
  final LabClient Function(NjustSession session) createLabClient;

  static Future<void> open(BuildContext context) => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => const AgendaPage()),
      );

  @override
  State<AgendaPage> createState() => _AgendaPageState();
}

class _AgendaPageState extends State<AgendaPage> {
  _AgendaView _view = _AgendaView.day;
  DateTime _day = ScheduleTimeFormat.todayBeijing();
  bool _isLoadingLabs = false;

  void _move(int direction) => setState(() {
        _day = switch (_view) {
          _AgendaView.day =>
            DateTime(_day.year, _day.month, _day.day + direction),
          _AgendaView.week =>
            DateTime(_day.year, _day.month, _day.day + direction * 7),
          _AgendaView.month => DateTime(_day.year, _day.month + direction),
        };
      });

  Future<void> _loadLabs() async {
    final controller = AppScope.of(context);
    final loginVm = controller.loginViewModel;
    final l10n = context.l10n;
    if (!loginVm.hasSessionCookies) {
      showXgMessage(context, l10n.schoolSiteNeedsLogin);
      return;
    }
    final epoch = loginVm.sessionEpoch;
    final client = widget.createLabClient(controller.session);
    setState(() => _isLoadingLabs = true);
    try {
      final tables = await loginVm.runWithAutoRelogin(client.loadAllTasks);
      // Somebody else has signed in meanwhile.
      if (loginVm.sessionEpoch != epoch) return;
      await controller.agendaViewModel.saveLabTables(tables);
      if (mounted) {
        showXgMessage(
          context,
          l10n.agendaLabsLoaded(controller.agendaViewModel.labs.length),
        );
      }
    } catch (e) {
      if (mounted) showXgMessage(context, describeSiteError(context, e));
    } finally {
      if (mounted) setState(() => _isLoadingLabs = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final settingsVm = controller.settingsViewModel;
    final l10n = context.l10n;
    final canLoadLabs = PanDownloadService.isSupported &&
        !controller.loginViewModel.isDemoMode;
    return ListenableBuilder(
      listenable: Listenable.merge([
        controller.agendaViewModel,
        controller.courseNotesViewModel,
        controller.examsViewModel,
        settingsVm,
        liveClock,
      ]),
      builder: (context, _) {
        final now = ScheduleTimeFormat.nowBeijing();
        final showsTray = settingsVm.settings.showAgendaTray;
        return XgScaffold(
          title: l10n.featureAgendaTitle,
          actions: [
            if (canLoadLabs)
              IconButton(
                key: const ValueKey('agenda_load_labs'),
                tooltip: l10n.agendaLoadLabs,
                onPressed: _isLoadingLabs ? null : _loadLabs,
                icon: _isLoadingLabs
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.science_outlined),
              ),
            PopupMenuButton<void>(
              key: const ValueKey('agenda_menu'),
              itemBuilder: (context) => [
                CheckedPopupMenuItem(
                  checked: showsTray,
                  onTap: () => settingsVm.update(
                    settingsVm.settings.copyWith(showAgendaTray: !showsTray),
                  ),
                  child: Text(l10n.agendaShowTray),
                ),
              ],
            ),
          ],
          body: Column(
            children: [
              Expanded(child: _buildList(context, controller.agenda, now)),
              AgendaQuickAdd(
                day: _day,
                onAdded: (task) => setState(() => _day = agendaDay(task.due)),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildList(BuildContext context, Agenda agenda, DateTime now) {
    final l10n = context.l10n;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      children: [
        SegmentedButton<_AgendaView>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: _AgendaView.day,
              label: Text(l10n.agendaViewDay),
            ),
            ButtonSegment(
              value: _AgendaView.week,
              label: Text(l10n.agendaViewWeek),
            ),
            ButtonSegment(
              value: _AgendaView.month,
              label: Text(l10n.agendaViewMonth),
            ),
          ],
          selected: {_view},
          onSelectionChanged: (views) => setState(() => _view = views.single),
        ),
        const SizedBox(height: 4),
        _buildPeriod(context, now),
        const SizedBox(height: 4),
        ...switch (_view) {
          _AgendaView.day => _buildDay(context, agenda, now),
          _AgendaView.week => _buildWeek(context, agenda, now),
          _AgendaView.month => [
              XgCard(
                child: AgendaMonthGrid(
                  agenda: agenda,
                  selected: _day,
                  today: now,
                  onSelected: (day) => setState(() => _day = day),
                ),
              ),
              _buildCard(
                agendaDayLabel(l10n, _day, now),
                agenda.on(_day),
                now,
              ),
            ],
        },
      ],
    );
  }

  DateTime get _monday =>
      DateTime(_day.year, _day.month, _day.day + 1 - _day.weekday);

  Widget _buildPeriod(BuildContext context, DateTime now) {
    final l10n = context.l10n;
    final monday = _monday;
    final sunday = DateTime(monday.year, monday.month, monday.day + 6);
    return Row(
      children: [
        IconButton(
          key: const ValueKey('agenda_previous'),
          tooltip: l10n.agendaPrevious,
          onPressed: () => _move(-1),
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: Text(
            switch (_view) {
              _AgendaView.day => agendaDayLabel(l10n, _day, now),
              _AgendaView.week => '${l10n.monthDay(monday.month, monday.day)}'
                  ' – ${l10n.monthDay(sunday.month, sunday.day)}',
              _AgendaView.month => l10n.agendaMonth(_day.year, _day.month),
            },
            key: const ValueKey('agenda_period'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        if (agendaDaysBetween(_day, now) != 0)
          IconButton(
            key: const ValueKey('agenda_today'),
            tooltip: l10n.scheduleBackToToday,
            onPressed: () => setState(() => _day = agendaDay(now)),
            icon: const Icon(Icons.today_rounded),
          ),
        IconButton(
          key: const ValueKey('agenda_next'),
          tooltip: l10n.agendaNext,
          onPressed: () => _move(1),
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }

  List<Widget> _buildDay(BuildContext context, Agenda agenda, DateTime now) {
    final l10n = context.l10n;
    final isToday = agendaDaysBetween(_day, now) == 0;
    final overdue = isToday ? agenda.overdue(now) : const <AgendaEntry>[];
    final undated = isToday ? agenda.undated : const <AgendaEntry>[];
    return [
      if (overdue.isNotEmpty)
        _buildCard(l10n.agendaOverdue, overdue, now, showsDay: true),
      _buildCard(agendaDayLabel(l10n, _day, now), agenda.on(_day), now),
      if (undated.isNotEmpty) _buildCard(l10n.agendaUndated, undated, now),
    ];
  }

  List<Widget> _buildWeek(BuildContext context, Agenda agenda, DateTime now) {
    final monday = _monday;
    return [
      for (var d = 0; d < 7; d++)
        if (DateTime(monday.year, monday.month, monday.day + d) case final day)
          _buildCard(
            agendaDayLabel(context.l10n, day, now),
            agenda.on(day),
            now,
          ),
    ];
  }

  Widget _buildCard(
    String title,
    List<AgendaEntry> entries,
    DateTime now, {
    bool showsDay = false,
  }) =>
      XgCard(
        title: title,
        child: entries.isEmpty
            ? Text(
                context.l10n.agendaNothing,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              )
            : Column(
                children: [
                  for (final entry in entries)
                    AgendaEntryTile(entry: entry, now: now, showDay: showsDay),
                ],
              ),
      );
}
