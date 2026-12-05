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
          SnackBar(content: Text('已将「${pendingKind.title}」添加到桌面！')),
        );
    } else {
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      final ctrl = messenger.showSnackBar(
        SnackBar(
          content: const Text('暂未检测到小组件添加到桌面，可查看权限与手动添加指引'),
          duration: const Duration(seconds: 4),
          persist: false,
          action: SnackBarAction(
            label: '查看帮助',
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
        SnackBar(content: Text('已将「${kind.title}」添加到桌面！')),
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
        vendorName: '小米 HyperOS / MIUI',
        manualSteps:
            '1. 回到手机桌面双指捏合，点击「添加小部件」；\n'
            '2. 右上角直接搜索「JJYY」，或滑到最底部点「支持小部件的应用 / 安卓小部件」；\n'
            '3. 找到「JJYY课表」并选择对应尺寸拖到桌面。',
      );
    }
    if (id.contains('vivo') || id.contains('iqoo')) {
      return (
        vendorName: 'vivo / iQOO OriginOS',
        manualSteps:
            '1. 回到手机桌面双指捏合或长按空白处，打开「原子组件」；\n'
            '2. 一直滑到底部，进入「传统小组件 / 安卓小组件」；\n'
            '3. 找到「JJYY课表」并拖放至桌面。',
      );
    }
    if (id.contains('oppo') ||
        id.contains('oneplus') ||
        id.contains('realme')) {
      return (
        vendorName: 'OPPO / 一加 / 真我 ColorOS',
        manualSteps:
            '1. 回到手机桌面双指捏合，点击左上角「+」；\n'
            '2. 下滑到系统卡片底部的「其他 / 安卓小组件」；\n'
            '3. 找到「JJYY课表」并点击或拖到桌面。',
      );
    }
    if (id.contains('huawei') || id.contains('honor')) {
      return (
        vendorName: '华为鸿蒙 / 荣耀 MagicOS',
        manualSteps:
            '1. 回到手机桌面双指捏合，点底部「窗口小工具」（部分机型需在「服务卡片」页最底部点「经典小工具 / 安卓小组件」）；\n'
            '2. 找到「JJYY课表」并选择样式添加。',
      );
    }
    return (
      vendorName: '当前手机桌面',
      manualSteps:
          '1. 若应用内添加被系统拦截，请先点击下方按钮在应用权限中允许「桌面快捷方式」；\n'
          '2. 也可回到桌面双指捏合或长按空白处 → 选择「小组件 / 窗口小工具 / 安卓小组件」→ 搜索或下滑找到「JJYY课表」拖入桌面；\n'
          '3. 若提示桌面空间不足，请先切换到有空位的桌面页。',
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
                      reasonBlocked ? '未弹出系统添加框？2 步解决' : '桌面小组件添加指引',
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
                    '国产安卓系统默认会静默拦截应用内「${kind != null ? '添加${kind.title}' : '添加到桌面'}」请求。请先允许「桌面快捷方式」权限，或从手机桌面小组件抽屉添加。',
                    style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                          height: 1.45,
                          color: scheme.onSecondaryContainer,
                        ),
                  ),
                ),
              const SizedBox(height: 14),
              Text(
                '方法一：一键开启「桌面快捷方式」权限',
                style: Theme.of(ctx)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text(
                '在打开的权限管理页中，找到「桌面快捷方式 / 创建桌面快捷方式」并设为「始终允许」，返回后再次点击「添加到桌面」。',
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
                  label: const Text('去开启“桌面快捷方式”权限'),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '方法二：从${oem.vendorName}手动添加',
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
                title: const Text('桌面小组件与上课提醒'),
              ),
              body: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 48),
                children: [
                  Row(
                    children: [
                      Text(
                        'Android 桌面小组件',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const Spacer(),
                      TextButton.icon(
                        key: const ValueKey('widget_help_header_btn'),
                        onPressed: () => _showWidgetAddGuideSheet(
                          context,
                          status: _widgetStatus,
                        ),
                        icon: const Icon(Icons.help_outline_rounded, size: 16),
                        label: const Text('找不到小组件？'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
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
                          title: const Text('无法添加或找不到小组件？查看解决指南'),
                          subtitle: const Text('开启“桌面快捷方式”权限与各品牌手机桌面入口指引'),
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
                            await _refreshStatus();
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
                              await _refreshStatus();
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
                  const SizedBox(height: 16),
                  Text(
                    '后台自动同步与新成绩/考试通知',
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
            title: const Text('定时后台拉取成绩与考试'),
            subtitle: Text(
              isDemo
                  ? '演示模式下无法启用教务后台同步，请退出并使用真实学号登录'
                  : '利用 WorkManager 后台静默同步；若触发验证码会立即暂停并推送通知，绝不死循环重试',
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
                  '后台同步周期（联网时执行）',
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
                        label: Text('每$h小时'),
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
            title: const Text('新出成绩推送通知'),
            subtitle: const Text('教务录入新课程成绩后立即推送高优先级提醒'),
            value: rSettings.notifyNewScores == true,
            onChanged: (v) => sys.updateReminderSettings(
              rSettings.copyWith(notifyNewScores: v),
            ),
          ),
          const Divider(height: 1),
          SwitchListTile(
            title: const Text('新排考试推送通知'),
            subtitle: const Text('教务系统新增考场与座位安排后立即提醒'),
            value: rSettings.notifyNewExams == true,
            onChanged: (v) => sys.updateReminderSettings(
              rSettings.copyWith(notifyNewExams: v),
            ),
          ),
          const Divider(height: 1),
          SwitchListTile(
            title: const Text('课表变动推送通知'),
            subtitle: const Text('调停课、换教室或周次变动时通知并写入变动记录'),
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
            title: Text(hasCreds ? 'Keystore 硬件加密凭据已保存' : '未保存后台重登密码（仅复用 Cookie）'),
            subtitle: Text(
              lastTime.isNotEmpty
                  ? '最近后台同步：$lastTime · $lastSummary'
                  : '在“教务同步”页面登录时勾选即可安全托管',
            ),
            trailing: hasCreds
                ? TextButton(
                    onPressed: () async {
                      await sys.deleteVaultSecret('ids_student_id');
                      await sys.deleteVaultSecret('ids_password');
                      await _refreshStatus();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('已清除 Keystore 中的后台凭据')),
                        );
                      }
                    },
                    child: const Text('清除凭据'),
                  )
                : null,
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(Icons.play_circle_outline_rounded, color: scheme.primary),
            title: const Text('立即触发一次后台同步任务'),
            subtitle: const Text('提交 WorkManager 一次性联网任务检验后台同步'),
            onTap: () async {
              final ok = await sys.triggerBackgroundSyncNow();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok ? '已触发后台同步任务，稍后下拉刷新状态即可查看结果' : '仅 Android 真机支持 WorkManager 调度',
                    ),
                  ),
                );
              }
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(Icons.battery_saver_outlined, color: scheme.tertiary),
            title: const Text('忽略电池优化与国产 ROM 保活指南'),
            subtitle: const Text('小米/OPPO/vivo/华为后台限制关闭说明与快捷入口'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showRomKeepAliveSheet(context, sys),
          ),
          const Divider(height: 1),
          SwitchListTile(
            secondary: Icon(Icons.bolt_rounded, color: scheme.primary),
            title: const Text('Android 16 实况课程进度通知'),
            subtitle: const Text(
              '上课期间在状态栏与通知栏常驻显示当前课程进度与剩余时间（Android 7-15 自动兼容进度条样式）',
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
            title: const Text('发送实况课程进度预览'),
            subtitle: const Text('立即展示一条实时课程进度条通知检验效果'),
            onTap: () async {
              final ok = await sys.previewLiveCourseNotification();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok ? '已发送实况课程进度通知预览' : '仅 Android 真机支持实况进度通知',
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
                '系统后台运行优化指南',
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              const Text(
                '• 系统通用：将「JJYY课表」设为“不限制/无限制”电池策略。\n'
                '• 小米澎湃/MIUI：应用信息 → 省电策略 → 无限制；开启自启动。\n'
                '• 华为鸿蒙/OPPO/vivo：电池/耗电管理 → 允许完全后台行为与关联启动。',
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
                      child: const Text('打开应用权限页'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        sys.openBatteryOptimizationSettings();
                      },
                      child: const Text('打开电池优化设置'),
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
                '已在桌面添加 $installedCount 个',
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
        child: Text(installedCount > 0 ? '再添加' : '添加到桌面'),
      ),
    );
  }
}
