import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../services/system_integration_service.dart';
import '../widgets/liquid_glass.dart';

class ReminderWidgetSettingsPage extends StatefulWidget {
  const ReminderWidgetSettingsPage({super.key});

  @override
  State<ReminderWidgetSettingsPage> createState() =>
      _ReminderWidgetSettingsPageState();
}

class _ReminderWidgetSettingsPageState
    extends State<ReminderWidgetSettingsPage> {
  ReminderPermissionStatus _permStatus = ReminderPermissionStatus.unknown;
  bool _loadingPerm = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshPermissions());
  }

  Future<void> _refreshPermissions() async {
    if (!mounted) return;
    setState(() => _loadingPerm = true);
    final sys = AppScope.of(context).systemIntegrationService;
    final status = await sys.getPermissionStatus();
    if (!mounted) return;
    setState(() {
      _permStatus = status;
      _loadingPerm = false;
    });
  }

  Future<void> _ensureNotificationPermission() async {
    final sys = AppScope.of(context).systemIntegrationService;
    await sys.requestNotificationPermission();
    await _refreshPermissions();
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
                title: const Text('桌面小组件与上课提醒'),
              ),
              body: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 48),
                children: [
                  Text(
                    'Android 桌面小组件',
                    style: Theme.of(context).textTheme.titleSmall,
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
                        SwitchListTile(
                          secondary: Icon(
                            Icons.palette_outlined,
                            color: scheme.primary,
                          ),
                          title: const Text('小组件跟随主题配色'),
                          subtitle: const Text('同步应用的深浅色模式与当前课表强调色'),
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
                          title: const Text('立即刷新全部桌面小组件'),
                          subtitle: const Text('同步最新课表、调课与近期考试倒计时'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            await controller.syncNativeWidgetsAndReminders();
                            final ok = await sys.refreshWidgets();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok ? '已刷新桌面小组件快照' : '请在 Android 真机上添加桌面小组件',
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
                    '系统通知与闹钟权限',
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
                          title: const Text('系统通知权限'),
                          subtitle: Text(
                            _loadingPerm
                                ? '检查中...'
                                : (_permStatus.notificationsGranted
                                    ? '已允许发送上课与考试提醒'
                                    : '未开启通知权限，点击授权'),
                          ),
                          trailing: _permStatus.notificationsGranted
                              ? null
                              : TextButton(
                                  onPressed: _ensureNotificationPermission,
                                  child: const Text('去开启'),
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
                          title: const Text('精确闹钟权限（准点触发）'),
                          subtitle: Text(
                            _permStatus.exactAlarmGranted
                                ? '已授权准点闹钟调度'
                                : '未授予时将自动降级为非精确省电调度',
                          ),
                          trailing: TextButton(
                            onPressed: () async {
                              await sys.openExactAlarmSettings();
                              await _refreshPermissions();
                            },
                            child: Text(
                              _permStatus.exactAlarmGranted ? '查看' : '去设置',
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: Icon(
                            Icons.send_outlined,
                            color: scheme.primary,
                          ),
                          title: const Text('发送测试提醒通知'),
                          subtitle: const Text('立即检验当前通知栏与点击跳转是否正常'),
                          onTap: () async {
                            final ok = await sys.sendTestNotification();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? '测试通知已发送，请查看系统通知栏'
                                        : '发送失败，请先允许通知权限（仅支持 Android 端）',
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
                    '上课前本地提醒',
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
                          title: const Text('开启课前提醒'),
                          subtitle: const Text('自动跳过无课周次与手动停课周次'),
                          value: rSettings.courseReminderEnabled,
                          onChanged: (v) async {
                            if (v && !_permStatus.notificationsGranted) {
                              await _ensureNotificationPermission();
                            }
                            await sys.updateReminderSettings(
                              rSettings.copyWith(courseReminderEnabled: v),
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
                                '提前提醒时间（当前：提前 ${rSettings.courseLeadMinutes} 分钟）',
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
                                      label: Text('提前$min分钟'),
                                      selected:
                                          rSettings.courseLeadMinutes == min,
                                      onSelected: (_) =>
                                          sys.updateReminderSettings(
                                        rSettings.copyWith(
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
                            leading: const Icon(Icons.notifications_paused_outlined),
                            title: Text(
                              '单科免打扰'
                              '${rSettings.mutedCourseNames.isNotEmpty ? '（已静音 ${rSettings.mutedCourseNames.length} 门）' : ''}',
                            ),
                            subtitle: const Text('勾选不想接收课前提醒的课程'),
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
                    '考试倒计时提醒',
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
                          title: const Text('开启考试提醒'),
                          subtitle: const Text('推送考试时间、考场地点与座位号'),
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
                          title: const Text('考前一天晚上 20:00 预提醒'),
                          subtitle: const Text('提前核对证件、文具与考场'),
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
                                '开考前提醒（提前 ${rSettings.examLeadMinutes} 分钟）',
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
                                      label: Text('提前$min分钟'),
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
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildWidgetTile(
    BuildContext context, {
    required HomeWidgetKind kind,
    required SystemIntegrationService sys,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final icon = switch (kind) {
      HomeWidgetKind.todayList => Icons.view_agenda_outlined,
      HomeWidgetKind.nextCourse => Icons.upcoming_outlined,
      HomeWidgetKind.weekOverview => Icons.calendar_view_week_outlined,
    };
    return ListTile(
      leading: Icon(icon, color: scheme.primary),
      title: Text(kind.title),
      subtitle: Text(kind.subtitle),
      trailing: FilledButton.tonal(
        onPressed: () async {
          final ok = await sys.requestPinWidget(kind);
          if (context.mounted && !ok) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('当前启动器暂不支持自动固定，可在桌面双指捏合后手动添加 JJYY课表 小组件'),
              ),
            );
          }
        },
        child: const Text('添加到桌面'),
      ),
    );
  }
}
