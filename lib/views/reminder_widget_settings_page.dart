import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../services/system_integration_service.dart';
import '../widgets/liquid_glass.dart';
import '../l10n/l10n.dart';
import '../widgets/donate_action_button.dart';

class ReminderWidgetSettingsPage extends StatefulWidget {
  const ReminderWidgetSettingsPage({super.key});

  @override
  State<ReminderWidgetSettingsPage> createState() =>
      _ReminderWidgetSettingsPageState();
}

class _ReminderWidgetSettingsPageState extends State<ReminderWidgetSettingsPage>
    with WidgetsBindingObserver {
  ReminderPermissionStatus _permStatus = ReminderPermissionStatus.unknown;
  HomeWidgetStatus _widgetStatus = HomeWidgetStatus.empty;
  Map<String, dynamic> _bgSyncStatus = const {};
  bool _loadingPerm = false;
  bool _pinInFlight = false;
  bool _lostFocusDuringPin = false;
  HomeWidgetKind? _pendingPinnedKind;
  int _pendingBeforeCount = 0;
  ScaffoldMessengerState? _messenger;
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _pinSnackBar;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshStatus());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.maybeOf(context);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_pinSnackBar != null) {
      _messenger?.hideCurrentSnackBar();
      _pinSnackBar = null;
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (_pinInFlight) {
        _lostFocusDuringPin = true;
      }
    } else if (state == AppLifecycleState.resumed) {
      _onAppResumed();
    }
  }

  Future<void> _onAppResumed() async {
    await _refreshStatus();
    final pendingKind = _pendingPinnedKind;
    if (!mounted || pendingKind == null) return;
    _pendingPinnedKind = null;
    final afterCount = _widgetStatus.countOf(pendingKind);
    if (afterCount > _pendingBeforeCount) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(context.l10n.remind0(pendingKind.title))),
        );
    } else {
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      final ctrl = messenger.showSnackBar(
        SnackBar(
          content: Text(context.l10n.remind1),
          duration: const Duration(seconds: 4),
          persist: false,
          action: SnackBarAction(
            label: context.l10n.remind2,
            onPressed: () {
              if (!mounted) return;
              _showWidgetAddGuideSheet(
                context,
                status: _widgetStatus,
                kind: pendingKind,
                reasonBlocked: true,
              );
            },
          ),
        ),
      );
      _pinSnackBar = ctrl;
      ctrl.closed.whenComplete(() {
        if (_pinSnackBar == ctrl) _pinSnackBar = null;
      });
    }
  }

  Future<void> _refreshStatus() async {
    if (!mounted) return;
    setState(() => _loadingPerm = true);
    final sys = AppScope.of(context).systemIntegrationService;
    final results = await Future.wait<Object>([
      sys.getPermissionStatus(),
      sys.getWidgetStatus(),
      sys.getBackgroundSyncStatus(),
    ]);
    if (!mounted) return;
    setState(() {
      _permStatus = results[0] as ReminderPermissionStatus;
      _widgetStatus = results[1] as HomeWidgetStatus;
      _bgSyncStatus = results[2] as Map<String, dynamic>;
      _loadingPerm = false;
    });
  }

  Future<void> _ensureNotificationPermission() async {
    final sys = AppScope.of(context).systemIntegrationService;
    await sys.requestNotificationPermission();
    await _refreshStatus();
  }

  Future<void> _handlePinWidget(HomeWidgetKind kind) async {
    final controller = AppScope.of(context);
    final sys = controller.systemIntegrationService;
    await controller.syncNativeWidgetsAndReminders();
    final beforeStatus = await sys.getWidgetStatus();
    if (!mounted) return;

    _pinInFlight = true;
    _lostFocusDuringPin = false;
    _pendingPinnedKind = null;
    _pendingBeforeCount = beforeStatus.countOf(kind);

    final ok = await sys.requestPinWidget(kind);
    if (!mounted) {
      _pinInFlight = false;
      return;
    }

    if (!ok) {
      _pinInFlight = false;
      await _showWidgetAddGuideSheet(
        context,
        status: beforeStatus,
        kind: kind,
        reasonBlocked: true,
      );
      return;
    }

    await Future<void>.delayed(const Duration(milliseconds: 750));
    if (!mounted) {
      _pinInFlight = false;
      return;
    }
    final afterStatus = await sys.getWidgetStatus();
    _pinInFlight = false;
    if (!mounted) return;
    setState(() => _widgetStatus = afterStatus);

    if (afterStatus.countOf(kind) > beforeStatus.countOf(kind)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.remind3(kind.title))),
      );
      return;
    }

    if (!_lostFocusDuringPin) {
      await _showWidgetAddGuideSheet(
        context,
        status: afterStatus,
        kind: kind,
        reasonBlocked: true,
      );
      return;
    }

    _pendingPinnedKind = kind;
  }

  ({String vendorName, String manualSteps}) _resolveOemGuide(
    HomeWidgetStatus status,
  ) {
    final id = '${status.manufacturer} ${status.brand}'.toLowerCase();
    if (id.contains('xiaomi') || id.contains('redmi') || id.contains('poco')) {
      return (
        vendorName: context.l10n.remind4,
        manualSteps:
            context.l10n.remind5,
      );
    }
    if (id.contains('vivo') || id.contains('iqoo')) {
      return (
        vendorName: 'vivo / iQOO OriginOS',
        manualSteps:
            context.l10n.remind6,
      );
    }
    if (id.contains('oppo') ||
        id.contains('oneplus') ||
        id.contains('realme')) {
      return (
        vendorName: context.l10n.remind7,
        manualSteps:
            context.l10n.remind8,
      );
    }
    if (id.contains('huawei') || id.contains('honor')) {
      return (
        vendorName: context.l10n.remind9,
        manualSteps:
            context.l10n.remind10,
      );
    }
    return (
      vendorName: context.l10n.remind11,
      manualSteps:
          context.l10n.remind12,
    );
  }

  Future<void> _showWidgetAddGuideSheet(
    BuildContext context, {
    required HomeWidgetStatus status,
    HomeWidgetKind? kind,
    bool reasonBlocked = false,
  }) async {
    final sys = AppScope.of(context).systemIntegrationService;
    final scheme = Theme.of(context).colorScheme;
    final oem = _resolveOemGuide(status);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.widgets_outlined, color: scheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      reasonBlocked ? context.l10n.remind13 : context.l10n.remind14,
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (reasonBlocked)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.secondaryContainer.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    context.l10n.remindBlockedHint(kind != null ? context.l10n.remindAddKind(kind.title) : context.l10n.remind96),
                    style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                          height: 1.45,
                          color: scheme.onSecondaryContainer,
                        ),
                  ),
                ),
              const SizedBox(height: 14),
              Text(
                context.l10n.remind16,
                style: Theme.of(ctx)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text(
                context.l10n.remind17,
                style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.45,
                    ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const ValueKey('open_shortcut_perm_btn'),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await sys.openAppPermissionSettings();
                  },
                  icon: const Icon(Icons.security_rounded, size: 18),
                  label: Text(context.l10n.remind18),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                context.l10n.remind19(oem.vendorName),
                style: Theme.of(ctx)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  oem.manualSteps,
                  style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                        height: 1.55,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final sys = controller.systemIntegrationService;
    final settingsVm = controller.settingsViewModel;
    final scheduleVm = controller.scheduleViewModel;
    final scheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: Listenable.merge([sys, settingsVm, scheduleVm]),
      builder: (context, _) {
        final rSettings = sys.reminderSettings;
        final liquidGlass = settingsVm.settings.liquidGlass;
        final courseNames = scheduleVm.allBaseCourses
            .map((c) => c.name.trim())
            .where((n) => n.isNotEmpty)
            .toSet()
            .toList()
          ..sort();

        return Stack(
          fit: StackFit.expand,
          children: [
            if (liquidGlass) const LiquidGlassBackdrop(),
            Scaffold(
              backgroundColor: liquidGlass ? Colors.transparent : null,
              appBar: AppBar(
                flexibleSpace:
                    liquidGlass ? const LiquidGlassAppBarBackground() : null,
                title: Text(context.l10n.remind20),
                actions: const [DonateActionButton()],
              ),
              body: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 48),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.l10n.remind21,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      Flexible(
                        child: TextButton.icon(
                          key: const ValueKey('widget_help_header_btn'),
                          onPressed: () => _showWidgetAddGuideSheet(
                            context,
                            status: _widgetStatus,
                          ),
                          icon: const Icon(Icons.help_outline_rounded, size: 16),
                          label: Text(
                            context.l10n.remind22,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  LiquidGlassCard(
                    enabled: liquidGlass,
                    child: Column(
                      children: [
                        for (var i = 0; i < HomeWidgetKind.values.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
                          _buildWidgetTile(
                            context,
                            kind: HomeWidgetKind.values[i],
                            sys: sys,
                          ),
                        ],
                        const Divider(height: 1),
                        ListTile(
                          key: const ValueKey('widget_guide_tile'),
                          leading: Icon(
                            Icons.tips_and_updates_outlined,
                            color: scheme.tertiary,
                          ),
                          title: Text(context.l10n.remind23),
                          subtitle: Text(context.l10n.remind24),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _showWidgetAddGuideSheet(
                            context,
                            status: _widgetStatus,
                          ),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          secondary: Icon(
                            Icons.palette_outlined,
                            color: scheme.primary,
                          ),
                          title: Text(context.l10n.remind25),
                          subtitle: Text(context.l10n.remind26),
                          value: rSettings.widgetFollowTheme,
                          onChanged: (v) => sys.updateReminderSettings(
                            rSettings.copyWith(widgetFollowTheme: v),
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: Icon(
                            Icons.refresh_rounded,
                            color: scheme.primary,
                          ),
                          title: Text(context.l10n.remind27),
                          subtitle: Text(context.l10n.remind28),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            await controller.syncNativeWidgetsAndReminders();
                            final ok = await sys.refreshWidgets();
                            await _refreshStatus();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok ? context.l10n.remind29 : context.l10n.remind30,
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    context.l10n.remind31,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 6),
                  LiquidGlassCard(
                    enabled: liquidGlass,
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(
                            _permStatus.notificationsGranted
                                ? Icons.notifications_active_outlined
                                : Icons.notifications_off_outlined,
                            color: _permStatus.notificationsGranted
                                ? const Color(0xFF16A34A)
                                : scheme.error,
                          ),
                          title: Text(context.l10n.remind32),
                          subtitle: Text(
                            _loadingPerm
                                ? context.l10n.remind33
                                : (_permStatus.notificationsGranted
                                    ? context.l10n.remind34
                                    : context.l10n.remind35),
                          ),
                          trailing: _permStatus.notificationsGranted
                              ? null
                              : TextButton(
                                  onPressed: _ensureNotificationPermission,
                                  child: Text(context.l10n.remind36),
                                ),
                          onTap: _ensureNotificationPermission,
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: Icon(
                            _permStatus.exactAlarmGranted
                                ? Icons.alarm_on_outlined
                                : Icons.alarm_outlined,
                            color: _permStatus.exactAlarmGranted
                                ? const Color(0xFF16A34A)
                                : scheme.tertiary,
                          ),
                          title: Text(context.l10n.remind37),
                          subtitle: Text(
                            _permStatus.exactAlarmGranted
                                ? context.l10n.remind38
                                : context.l10n.remind39,
                          ),
                          trailing: TextButton(
                            onPressed: () async {
                              await sys.openExactAlarmSettings();
                              await _refreshStatus();
                            },
                            child: Text(
                              _permStatus.exactAlarmGranted ? context.l10n.remind40 : context.l10n.remind41,
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: Icon(
                            Icons.send_outlined,
                            color: scheme.primary,
                          ),
                          title: Text(context.l10n.remind42),
                          subtitle: Text(context.l10n.remind43),
                          onTap: () async {
                            final ok = await sys.sendTestNotification();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? context.l10n.remind44
                                        : context.l10n.remind45,
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    context.l10n.remind46,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 6),
                  LiquidGlassCard(
                    enabled: liquidGlass,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SwitchListTile(
                          key: const ValueKey('course_reminder_switch'),
                          secondary: Icon(
                            Icons.schedule_outlined,
                            color: scheme.primary,
                          ),
                          title: Text(context.l10n.remind47),
                          subtitle: Text(context.l10n.remind48),
                          value: rSettings.courseReminderEnabled,
                          onChanged: (v) async {
                            if (v && !_permStatus.notificationsGranted) {
                              await _ensureNotificationPermission();
                            }
                            await sys.updateReminderSettings(
                              sys.reminderSettings.copyWith(
                                courseReminderEnabled: v,
                              ),
                            );
                          },
                        ),
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.l10n.remind49(rSettings.courseLeadMinutes),
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                children: [
                                  for (final min in const [10, 15, 20, 30])
                                    ChoiceChip(
                                      label: Text(context.l10n.remind50(min)),
                                      selected:
                                          rSettings.courseLeadMinutes == min,
                                      onSelected: (_) =>
                                          sys.updateReminderSettings(
                                        sys.reminderSettings.copyWith(
                                          courseLeadMinutes: min,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (courseNames.isNotEmpty) ...[
                          const Divider(height: 1),
                          ExpansionTile(
                            leading:
                                const Icon(Icons.notifications_paused_outlined),
                            title: Text(
                              '${context.l10n.remindMuteTitle}${rSettings.mutedCourseNames.isNotEmpty ? context.l10n.remindMutedCount(rSettings.mutedCourseNames.length) : ''}',
                            ),
                            subtitle: Text(context.l10n.remind52),
                            children: [
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 0, 16, 12),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      for (final name in courseNames)
                                        FilterChip(
                                          label: Text(name),
                                          selected: rSettings.mutedCourseNames
                                              .contains(name),
                                          visualDensity: VisualDensity.compact,
                                          onSelected: (_) =>
                                              sys.toggleCourseMuted(name),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    context.l10n.remind53,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 6),
                  LiquidGlassCard(
                    enabled: liquidGlass,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SwitchListTile(
                          key: const ValueKey('exam_reminder_switch'),
                          secondary: Icon(
                            Icons.event_available_outlined,
                            color: scheme.error,
                          ),
                          title: Text(context.l10n.remind54),
                          subtitle: Text(context.l10n.remind55),
                          value: rSettings.examReminderEnabled,
                          onChanged: (v) async {
                            if (v && !_permStatus.notificationsGranted) {
                              await _ensureNotificationPermission();
                            }
                            await sys.updateReminderSettings(
                              rSettings.copyWith(examReminderEnabled: v),
                            );
                          },
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          secondary: const Icon(Icons.nights_stay_outlined),
                          title: Text(context.l10n.remind56),
                          subtitle: Text(context.l10n.remind57),
                          value: rSettings.examDayBeforeEvening,
                          onChanged: rSettings.examReminderEnabled
                              ? (v) => sys.updateReminderSettings(
                                    rSettings.copyWith(examDayBeforeEvening: v),
                                  )
                              : null,
                        ),
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.l10n.remind58(rSettings.examLeadMinutes),
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                children: [
                                  for (final min in const [30, 60, 90])
                                    ChoiceChip(
                                      label: Text(context.l10n.remind59(min)),
                                      selected: rSettings.examLeadMinutes == min,
                                      onSelected: rSettings.examReminderEnabled
                                          ? (_) => sys.updateReminderSettings(
                                                rSettings.copyWith(
                                                  examLeadMinutes: min,
                                                ),
                                              )
                                          : null,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  LiquidGlassCard(
                    enabled: liquidGlass,
                    child: SwitchListTile(
                      key: const ValueKey('deadline_reminder_switch'),
                      secondary: Icon(
                        Icons.checklist_rounded,
                        color: scheme.secondary,
                      ),
                      title: Text(context.l10n.remindDeadlineSwitch),
                      subtitle: Text(context.l10n.remindDeadlineHint),
                      value: rSettings.deadlineReminderEnabled,
                      onChanged: (v) async {
                        if (v && !_permStatus.notificationsGranted) {
                          await _ensureNotificationPermission();
                        }
                        await sys.updateReminderSettings(
                          rSettings.copyWith(deadlineReminderEnabled: v),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    context.l10n.remind60,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 6),
                  _buildBackgroundSyncSection(
                    context,
                    sys: sys,
                    rSettings: rSettings,
                    liquidGlass: liquidGlass,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBackgroundSyncSection(
    BuildContext context, {
    required SystemIntegrationService sys,
    required dynamic rSettings,
    required bool liquidGlass,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final hasCreds = _bgSyncStatus['hasCredentials'] == true;
    final lastTime = (_bgSyncStatus['lastTime'] ?? '').toString();
    final lastSummary = (_bgSyncStatus['lastSummary'] ?? '').toString();
    final isDemo = AppScope.of(context).loginViewModel.isDemoMode;

    return LiquidGlassCard(
      enabled: liquidGlass,
      child: Column(
        children: [
          SwitchListTile(
            secondary: Icon(Icons.sync_rounded, color: scheme.primary),
            title: Text(context.l10n.remind61),
            subtitle: Text(
              isDemo
                  ? context.l10n.remind62
                  : context.l10n.remind63,
            ),
            value: !isDemo && rSettings.backgroundSyncEnabled == true,
            onChanged: isDemo
                ? null
                : (v) async {
                    await sys.updateReminderSettings(
                      sys.reminderSettings.copyWith(backgroundSyncEnabled: v),
                    );
                    await _refreshStatus();
                  },
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.remind64,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final h in const [1, 2, 6, 12, 24])
                      ChoiceChip(
                        label: Text(context.l10n.remind65(h)),
                        selected: rSettings.backgroundSyncIntervalHours == h,
                        onSelected: rSettings.backgroundSyncEnabled == true
                            ? (_) => sys.updateReminderSettings(
                                  rSettings.copyWith(
                                    backgroundSyncIntervalHours: h,
                                  ),
                                )
                            : null,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          SwitchListTile(
            title: Text(context.l10n.remind66),
            subtitle: Text(context.l10n.remind67),
            value: rSettings.notifyNewScores == true,
            onChanged: (v) => sys.updateReminderSettings(
              rSettings.copyWith(notifyNewScores: v),
            ),
          ),
          const Divider(height: 1),
          SwitchListTile(
            title: Text(context.l10n.remind68),
            subtitle: Text(context.l10n.remind69),
            value: rSettings.notifyNewExams == true,
            onChanged: (v) => sys.updateReminderSettings(
              rSettings.copyWith(notifyNewExams: v),
            ),
          ),
          const Divider(height: 1),
          SwitchListTile(
            title: Text(context.l10n.remind70),
            subtitle: Text(context.l10n.remind71),
            value: rSettings.notifyScheduleDiff == true,
            onChanged: (v) => sys.updateReminderSettings(
              rSettings.copyWith(notifyScheduleDiff: v),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(
              hasCreds ? Icons.verified_user_outlined : Icons.lock_open_outlined,
              color: hasCreds ? const Color(0xFF16A34A) : scheme.onSurfaceVariant,
            ),
            title: Text(hasCreds ? context.l10n.remind72 : context.l10n.remind73),
            subtitle: Text(
              lastTime.isNotEmpty
                  ? context.l10n.remind74(lastTime, lastSummary)
                  : context.l10n.remind75,
            ),
            trailing: hasCreds
                ? TextButton(
                    onPressed: () async {
                      await sys.deleteVaultSecret('ids_student_id');
                      await sys.deleteVaultSecret('ids_password');
                      await _refreshStatus();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(context.l10n.remind76)),
                        );
                      }
                    },
                    child: Text(context.l10n.remind77),
                  )
                : null,
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(Icons.play_circle_outline_rounded, color: scheme.primary),
            title: Text(context.l10n.remind78),
            subtitle: Text(context.l10n.remind79),
            onTap: () async {
              final ok = await sys.triggerBackgroundSyncNow();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok ? context.l10n.remind80 : context.l10n.remind81,
                    ),
                  ),
                );
              }
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(Icons.battery_saver_outlined, color: scheme.tertiary),
            title: Text(context.l10n.remind82),
            subtitle: Text(context.l10n.remind83),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showRomKeepAliveSheet(context, sys),
          ),
          const Divider(height: 1),
          SwitchListTile(
            secondary: Icon(Icons.bolt_rounded, color: scheme.primary),
            title: Text(context.l10n.remind84),
            subtitle: Text(
              context.l10n.remind85,
            ),
            value: rSettings.liveCourseNotificationEnabled == true,
            onChanged: (v) async {
              await sys.updateReminderSettings(
                rSettings.copyWith(liveCourseNotificationEnabled: v),
              );
              if (context.mounted) {
                await AppScope.of(context).syncNativeWidgetsAndReminders();
              }
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(Icons.timelapse_rounded, color: scheme.secondary),
            title: Text(context.l10n.remind86),
            subtitle: Text(context.l10n.remind87),
            onTap: () async {
              final ok = await sys.previewLiveCourseNotification();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok ? context.l10n.remind88 : context.l10n.remind89,
                    ),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showRomKeepAliveSheet(
    BuildContext context,
    SystemIntegrationService sys,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.remind90,
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n.remind91,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        sys.openAppPermissionSettings();
                      },
                      child: Text(context.l10n.remind92),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        sys.openBatteryOptimizationSettings();
                      },
                      child: Text(context.l10n.remind93),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWidgetTile(
    BuildContext context, {
    required HomeWidgetKind kind,
    required SystemIntegrationService sys,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final installedCount = _widgetStatus.countOf(kind);
    final icon = switch (kind) {
      HomeWidgetKind.todayList => Icons.view_agenda_outlined,
      HomeWidgetKind.nextCourse => Icons.upcoming_outlined,
      HomeWidgetKind.weekOverview => Icons.calendar_view_week_outlined,
    };
    return ListTile(
      leading: Icon(icon, color: scheme.primary),
      title: Text(kind.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(kind.subtitle),
          if (installedCount > 0) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF16A34A).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                context.l10n.remind94(installedCount),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF15803D),
                ),
              ),
            ),
          ],
        ],
      ),
      trailing: FilledButton.tonal(
        key: ValueKey('pin_widget_${kind.id}'),
        onPressed: () => _handlePinWidget(kind),
        child: Text(
          installedCount > 0
              ? context.l10n.remind95
              : context.l10n.remindPinButton,
        ),
      ),
    );
  }
}
