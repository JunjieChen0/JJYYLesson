import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/student_leave_models.dart';
import '../services/student_affairs_client.dart';
import '../services/student_leave_service.dart';
import '../utils/html_text.dart';
import '../widgets/student_affairs_widgets.dart';
import 'student_affairs_page.dart';
import 'student_leave_form_page.dart';

Color _stateColor(BuildContext context, LeaveState state) {
  final scheme = Theme.of(context).colorScheme;
  final isDark = scheme.brightness == Brightness.dark;
  return switch (state) {
    LeaveState.approved =>
      isDark ? const Color(0xFF81C784) : const Color(0xFF2E7D32),
    LeaveState.returned =>
      isDark ? const Color(0xFFFFB74D) : const Color(0xFFB45309),
    LeaveState.refused => scheme.error,
    LeaveState.waiting => scheme.primary,
    LeaveState.other => scheme.onSurfaceVariant,
  };
}

/// The student's leave requests.
class StudentLeavePage extends StatefulWidget {
  const StudentLeavePage({super.key, required this.client, this.service});

  final StudentAffairsClient client;

  /// Replaced in tests.
  final StudentLeaveService? service;

  @override
  State<StudentLeavePage> createState() => _StudentLeavePageState();
}

class _StudentLeavePageState extends State<StudentLeavePage> {
  final _loader = GlobalKey<XgLoaderState<LeaveOverview>>();
  late final StudentLeaveService _service =
      widget.service ?? StudentLeaveService(widget.client);
  List<LeaveRecord> _records = const [];
  int _total = 0;
  int _pages = 0;
  bool _loadingMore = false;
  bool _opening = false;

  Future<LeaveOverview> _load() async {
    final overview = await _service.loadOverview();
    _records = overview.records;
    _total = overview.total;
    _pages = 1;
    return overview;
  }

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    final before = _records;
    try {
      final more = await AppScope.of(context)
          .loginViewModel
          .runWithAutoRelogin(() => _service.loadMore(_pages + 1));
      // A refresh in between starts over from the first page.
      if (!mounted || !identical(before, _records)) return;
      setState(() {
        _records = [..._records, ...more];
        if (more.isEmpty) _total = _records.length;
        _pages++;
      });
    } catch (e) {
      if (mounted) showXgMessage(context, describeXgError(context, e));
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _startRequest() async {
    if (_opening) return;
    setState(() => _opening = true);
    LeaveFormData? form;
    try {
      form = await AppScope.of(context)
          .loginViewModel
          .runWithAutoRelogin(_service.loadForm);
    } catch (e) {
      if (mounted) showXgMessage(context, describeXgError(context, e));
    } finally {
      if (mounted) setState(() => _opening = false);
    }
    if (form == null || !mounted) return;
    if (form.config.needsNotice) {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (_) => _LeaveNoticeDialog(config: form!.config),
      );
      if (accepted != true || !mounted) return;
    }
    final result = await Navigator.push(
      context,
      MaterialPageRoute<LeaveFormResult>(
        builder: (_) => StudentLeaveFormPage(service: _service, form: form!),
      ),
    );
    if (result == null || !mounted) return;
    if (result == LeaveFormResult.submitted) {
      showXgMessage(context, context.l10n.leaveSubmitted);
    }
    await _loader.currentState?.reload();
  }

  Future<void> _openRecord(LeaveRecord record, LeaveConfig config) async {
    final changed = await Navigator.push(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => StudentLeaveDetailPage(
          client: widget.client,
          service: _service,
          record: record,
          config: config,
        ),
      ),
    );
    if (changed == true && mounted) await _loader.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return XgScaffold(
      title: l10n.leaveTitle,
      floatingButton: FloatingActionButton.extended(
        onPressed: _opening ? null : _startRequest,
        icon: _opening
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.add_rounded),
        label: Text(l10n.leaveNew),
      ),
      body: XgLoader<LeaveOverview>(
        key: _loader,
        client: widget.client,
        load: _load,
        builder: (context, overview) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            XgCard(
              child: Text(
                l10n.leaveSummary(
                  overview.times,
                  overview.days,
                  overview.hours,
                ),
              ),
            ),
            if (_records.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l10n.leaveEmpty, textAlign: TextAlign.center),
              ),
            for (final record in _records)
              XgCard(
                onTap: () => _openRecord(record, overview.config),
                child: _LeaveSummary(record: record),
              ),
            if (_records.length < _total)
              Center(
                child: TextButton(
                  onPressed: _loadingMore ? null : _loadMore,
                  child: Text(l10n.xgMore),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LeaveSummary extends StatelessWidget {
  const _LeaveSummary({required this.record});

  final LeaveRecord record;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              record.typeName,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            if (record.isRenewal) XgTag(l10n.leaveRenewalTag),
            if (record.status.isNotEmpty)
              XgTag(record.status, color: _stateColor(context, record.state)),
          ],
        ),
        const SizedBox(height: 6),
        XgField(l10n.leaveBegin, record.beginsAt),
        XgField(l10n.leaveEnd, record.endsAt),
        XgField(
          l10n.leaveLength,
          l10n.leaveDuration(record.days, record.hours, record.minutes),
        ),
        XgField(
          l10n.leavePlace,
          record.isOut ? record.place : l10n.leaveNotOut,
        ),
        XgField(l10n.leaveReason, record.reason),
      ],
    );
  }
}

/// The school's rules. They must stay open for a few seconds.
class _LeaveNoticeDialog extends StatefulWidget {
  const _LeaveNoticeDialog({required this.config});

  final LeaveConfig config;

  @override
  State<_LeaveNoticeDialog> createState() => _LeaveNoticeDialogState();
}

class _LeaveNoticeDialogState extends State<_LeaveNoticeDialog> {
  late int _seconds = widget.config.noticeSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (_seconds <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _seconds--);
      if (_seconds <= 0) timer.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.leaveNoticeTitle),
      content: SingleChildScrollView(
        child: Text(htmlToText(widget.config.noticeHtml)),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.panCancel),
        ),
        FilledButton(
          onPressed: _seconds > 0 ? null : () => Navigator.pop(context, true),
          child: Text(
            _seconds > 0
                ? l10n.leaveNoticeWait(_seconds)
                : l10n.leaveNoticeRead,
          ),
        ),
      ],
    );
  }
}

/// One request with its approval steps. Returns true when it changed.
class StudentLeaveDetailPage extends StatefulWidget {
  const StudentLeaveDetailPage({
    super.key,
    required this.client,
    required this.service,
    required this.record,
    required this.config,
  });

  final StudentAffairsClient client;
  final StudentLeaveService service;
  final LeaveRecord record;
  final LeaveConfig config;

  @override
  State<StudentLeaveDetailPage> createState() => _StudentLeaveDetailPageState();
}

class _StudentLeaveDetailPageState extends State<StudentLeaveDetailPage> {
  bool _cancelling = false;

  Future<void> _cancel() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.leaveCancel),
        content: Text(l10n.leaveCancelAsk),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.panCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.leaveCancel),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _cancelling = true);
    try {
      await AppScope.of(context)
          .loginViewModel
          .runWithAutoRelogin(() => widget.service.cancel(widget.record.id));
      if (!mounted) return;
      showXgMessage(context, l10n.leaveCancelled);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _cancelling = false);
      showXgMessage(context, describeXgError(context, e));
    }
  }

  /// Less common steps are done on the school's own page.
  Future<void> _openSchoolPage(String title, String path) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => StudentAffairsPage(
          client: widget.client,
          path: path,
          title: title,
        ),
      ),
    );
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return XgScaffold(
      title: l10n.leaveDetailTitle,
      body: XgLoader<LeaveDetail>(
        client: widget.client,
        load: () => widget.service.loadDetail(widget.record.id),
        builder: (context, detail) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            XgCard(child: _LeaveSummary(record: widget.record)),
            _buildActions(),
            XgCard(
              title: l10n.leaveInfo,
              child: Column(
                children: [
                  XgField(l10n.leavePhone, detail.phone),
                  XgField(l10n.leaveGuardian, detail.guardianName),
                  XgField(l10n.leaveGuardianPhone, detail.guardianPhone),
                  XgField(
                    l10n.leaveToldGuardian,
                    detail.toldGuardian ? l10n.leaveYes : l10n.leaveNo,
                  ),
                ],
              ),
            ),
            if (widget.record.isOut)
              XgCard(
                title: l10n.leaveOutInfo,
                child: Column(
                  children: [
                    XgField(l10n.leaveOutBegin, detail.outBeginsAt),
                    XgField(l10n.leaveOutEnd, detail.outEndsAt),
                    XgField(l10n.leaveTrip, detail.trip),
                    XgField(l10n.leaveContact, detail.contact),
                    XgField(l10n.leaveRelation, detail.contactRelation),
                    XgField(l10n.leaveContactPhone, detail.contactPhone),
                  ],
                ),
              ),
            if (detail.steps.isNotEmpty)
              XgCard(
                title: l10n.leaveProgress,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final step in detail.steps) _buildStep(step),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildActions() {
    final l10n = context.l10n;
    final record = widget.record;
    final config = widget.config;
    const listPath = '/leave/applyList';
    final id = Uri.encodeQueryComponent(record.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (record.canEdit)
            FilledButton.tonal(
              onPressed: () => _openSchoolPage(
                l10n.leaveEdit,
                '/leave/applyDetail?uuid=$id&type=edit',
              ),
              child: Text(l10n.leaveEdit),
            ),
          if (record.canCancel)
            FilledButton.tonal(
              onPressed: _cancelling ? null : _cancel,
              child: Text(l10n.leaveCancel),
            ),
          if (record.canReportBack && config.allowsReportBack)
            FilledButton.tonal(
              onPressed: () => _openSchoolPage(l10n.leaveReportBack, listPath),
              child: Text(l10n.leaveReportBack),
            ),
          if (record.canRenew && config.allowsRenewal)
            FilledButton.tonal(
              onPressed: () => _openSchoolPage(l10n.leaveRenew, listPath),
              child: Text(l10n.leaveRenew),
            ),
          if (record.hasProof && config.issuesProof)
            FilledButton.tonal(
              onPressed: () => _openSchoolPage(l10n.leaveProof, listPath),
              child: Text(l10n.leaveProof),
            ),
        ],
      ),
    );
  }

  Widget _buildStep(LeaveStep step) {
    final l10n = context.l10n;
    final (text, state) = switch (step.status) {
      1 => (l10n.leaveStepSent, LeaveState.waiting),
      3 => (l10n.leaveStepApproved, LeaveState.approved),
      5 => (l10n.leaveStepReturned, LeaveState.returned),
      7 => (l10n.leaveStepRefused, LeaveState.refused),
      9 => (l10n.leaveStepResent, LeaveState.waiting),
      _ => ('', LeaveState.other),
    };
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 5, right: 10),
            child: Icon(
              Icons.circle,
              size: 10,
              color: _stateColor(context, state),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  [step.name, step.person]
                      .where((text) => text.isNotEmpty)
                      .join(' · '),
                ),
                if (step.time.isNotEmpty) Text(step.time, style: muted),
                if (step.comment.isNotEmpty && step.status != 1)
                  Text(step.comment, style: muted),
              ],
            ),
          ),
          if (text.isNotEmpty) XgTag(text, color: _stateColor(context, state)),
        ],
      ),
    );
  }
}
