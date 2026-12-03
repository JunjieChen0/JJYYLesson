import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../app/app_scope.dart';
import '../data/course_color_sets.dart';
import '../data/release_notes.dart';
import '../models/app_settings.dart';
import '../models/schedule_result.dart';
import '../services/app_update_service.dart';
import '../viewmodels/settings_view_model.dart';
import '../widgets/app_about_dialog.dart';
import '../widgets/feedback_dialog.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/update_dialog.dart';
import '../widgets/whats_new_dialog.dart';
import 'backup_page.dart';
import 'feature_onboarding_page.dart';
import 'reminder_widget_settings_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final settingsVm = controller.settingsViewModel;
    final loginVm = controller.loginViewModel;
    final scheduleVm = controller.scheduleViewModel;
    final dateFmt = DateFormat('yyyy-MM-dd');

    return ListenableBuilder(
      listenable: Listenable.merge([settingsVm, loginVm, scheduleVm]),
      builder: (context, _) {
        final s = settingsVm.settings;
        final scheme = Theme.of(context).colorScheme;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final avatarBytes = s.decodeAvatarBytes();
        final activeColorSet = CourseColorSets.byId(s.colorSetId);
        final effectiveStart = scheduleVm.schedule.effectiveSemesterStart(
          overrideStart: s.semesterStartDate,
        );
        return Scaffold(
          backgroundColor: s.liquidGlass ? Colors.transparent : null,
          appBar: AppBar(
            flexibleSpace: s.liquidGlass
                ? const LiquidGlassAppBarBackground()
                : null,
            title: const Text('设置与外观'),
            actions: const [
              AppAboutActionButton(key: ValueKey('about_action_settings')),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              Text('账号与同步', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 6),
              LiquidGlassCard(
                enabled: s.liquidGlass,
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      leading: Tooltip(
                        message: avatarBytes != null ? '更换头像' : '上传头像',
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => _onAvatarTap(
                            context,
                            settingsVm,
                            s,
                            hasAvatar: avatarBytes != null,
                          ),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: scheme.primaryContainer,
                                foregroundColor: scheme.onPrimaryContainer,
                                backgroundImage: avatarBytes != null
                                    ? MemoryImage(avatarBytes)
                                    : null,
                                child: avatarBytes == null
                                    ? const Icon(Icons.person_rounded, size: 26)
                                    : null,
                              ),
                              Positioned(
                                right: -2,
                                bottom: -2,
                                child: Container(
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    color: scheme.primary,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: scheme.surface,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.camera_alt_rounded,
                                    size: 10,
                                    color: scheme.onPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      title: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            loginVm.isDemoMode
                                ? '演示体验模式（示例数据）'
                                : (loginVm.lastStudentId.isNotEmpty
                                    ? '学号：${loginVm.lastStudentId}'
                                    : '已登录教务账号'),
                            maxLines: 1,
                          ),
                        ),
                      ),
                      subtitle: Text(
                        loginVm.isDemoMode
                            ? '当前数据仅供体验预览，退出后将自动清空示例缓存'
                            : (avatarBytes != null ? '点击更换或恢复默认头像' : '点击上传自定义头像'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => _onAvatarTap(
                        context,
                        settingsVm,
                        s,
                        hasAvatar: avatarBytes != null,
                      ),
                      trailing: TextButton(
                        onPressed: () {
                          if (loginVm.isDemoMode) {
                            loginVm.logout(clearCachedData: false);
                          } else {
                            _confirmLogout(context);
                          }
                        },
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          loginVm.isDemoMode ? '退出演示' : '退出登录',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.sync_rounded),
                      title: const Text('教务同步与本地备份'),
                      subtitle: const Text(
                        '同步教务数据、导入导出备份',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const BackupPage(),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    KeyedSubtree(
                      key: controller.tourAnchors.settingsWidgetsTileKey,
                      child: ListTile(
                        leading: const Icon(Icons.widgets_outlined),
                        title: const Text('桌面小组件与上课提醒'),
                        subtitle: const Text(
                          '桌面课程卡片、课前与考前提醒',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => const ReminderWidgetSettingsPage(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text('学期配置', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 6),
              LiquidGlassCard(
                enabled: s.liquidGlass,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.today_outlined),
                      title: const Text('开学第一周周一'),
                      subtitle: Text(
                        '${dateFmt.format(effectiveStart)} '
                        '(${s.semesterStartDate != null ? '手动设置' : '自动匹配校历'})',
                      ),
                      trailing: s.semesterStartDate != null
                          ? TextButton(
                              onPressed: () async {
                                await settingsVm.update(
                                  s.copyWith(clearSemesterStartDate: true),
                                );
                                scheduleVm.jumpToToday(
                                  overrideStart: null,
                                  totalWeeks: s.totalWeeks,
                                );
                              },
                              child: const Text('恢复自动'),
                            )
                          : null,
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: effectiveStart,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          final snapped = ScheduleResult.snapToMonday(picked);
                          await settingsVm.update(
                            s.copyWith(semesterStartDate: snapped),
                          );
                          scheduleVm.jumpToToday(
                            overrideStart: snapped,
                            totalWeeks: s.totalWeeks,
                          );
                        }
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.view_week_outlined),
                      title: Text('学期总周数 (${s.totalWeeks} 周)'),
                      subtitle: Slider(
                        value: s.totalWeeks.toDouble(),
                        min: 12,
                        max: 25,
                        divisions: 13,
                        label: '${s.totalWeeks}周',
                        onChanged: (v) {
                          settingsVm.update(s.copyWith(totalWeeks: v.round()));
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text('主题与配色', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 6),
              LiquidGlassCard(
                enabled: s.liquidGlass,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          showSelectedIcon: false,
                          style: SegmentedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            visualDensity: VisualDensity.compact,
                          ),
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.system,
                              label: Text(
                                '跟随系统',
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              label: Text(
                                '浅色',
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              label: Text(
                                '深色',
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                          ],
                          selected: {s.themeMode},
                          onSelectionChanged: (v) =>
                              settingsVm.setThemeMode(v.first),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        '课程配色方案',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 8),
                      PopupMenuButton<String>(
                        key: const ValueKey('color_set_dropdown'),
                        tooltip: '切换课程配色方案',
                        position: PopupMenuPosition.under,
                        offset: const Offset(0, 6),
                        constraints: const BoxConstraints(
                          minWidth: 260,
                          maxHeight: 380,
                        ),
                        initialValue: s.colorSetId,
                        onSelected: (id) {
                          settingsVm.update(s.copyWith(colorSetId: id));
                        },
                        itemBuilder: (_) => [
                          for (final set in CourseColorSets.all)
                            PopupMenuItem<String>(
                              value: set.id,
                              child: Row(
                                children: [
                                  for (var k = 0; k < 3; k++)
                                    Container(
                                      width: 10,
                                      height: 10,
                                      margin: const EdgeInsets.only(right: 2.5),
                                      decoration: BoxDecoration(
                                        color:
                                            set.colors[k % set.colors.length],
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: scheme.outline
                                              .withValues(alpha: 0.35),
                                          width: 0.6,
                                        ),
                                      ),
                                    ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          set.name,
                                          style: TextStyle(
                                            fontWeight: set.id == s.colorSetId
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                          ),
                                        ),
                                        Text(
                                          set.description,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: scheme.onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (set.id == s.colorSetId)
                                    Icon(
                                      Icons.check_rounded,
                                      size: 18,
                                      color: scheme.primary,
                                    ),
                                ],
                              ),
                            ),
                        ],
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: s.liquidGlass
                                ? (isDark
                                    ? Colors.white.withValues(alpha: 0.07)
                                    : Colors.white.withValues(alpha: 0.48))
                                : scheme.surfaceContainerHighest
                                    .withValues(alpha: 0.55),
                            border: Border.all(
                              color: s.liquidGlass
                                  ? Colors.white.withValues(
                                      alpha: isDark ? 0.14 : 0.60,
                                    )
                                  : scheme.outlineVariant
                                      .withValues(alpha: 0.5),
                              width: 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              for (var k = 0; k < 3; k++)
                                Container(
                                  width: 11,
                                  height: 11,
                                  margin: const EdgeInsets.only(right: 3),
                                  decoration: BoxDecoration(
                                    color: activeColorSet
                                        .colors[k % activeColorSet.colors.length],
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: scheme.outline
                                          .withValues(alpha: 0.35),
                                      width: 0.6,
                                    ),
                                  ),
                                ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      activeColorSet.name,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      activeColorSet.description,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: scheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Divider(height: 22),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        secondary: Icon(
                          Icons.blur_on_rounded,
                          color: scheme.primary,
                        ),
                        title: const Text('液态玻璃效果'),
                        value: s.liquidGlass,
                        onChanged: (v) => settingsVm.update(
                          s.copyWith(liquidGlass: v),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text('课表背景图', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 6),
              LiquidGlassCard(
                enabled: s.liquidGlass,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.wallpaper_outlined),
                      title: const Text('选择背景图片'),
                      subtitle: Text(
                        s.backgroundImagePath ?? '未设置',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: s.backgroundImagePath != null
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () => settingsVm.update(
                                s.copyWith(clearBackgroundImage: true),
                              ),
                            )
                          : null,
                      onTap: () async {
                        final picker = ImagePicker();
                        final picked = await picker.pickImage(
                          source: ImageSource.gallery,
                        );
                        if (picked != null) {
                          await settingsVm.update(
                            s.copyWith(backgroundImagePath: picked.path),
                          );
                        }
                      },
                    ),
                    if (s.backgroundImagePath != null)
                      ListTile(
                        title: Text(
                          '背景不透明度 (${(s.backgroundOpacity * 100).round()}%)',
                        ),
                        subtitle: Slider(
                          value: s.backgroundOpacity,
                          min: 0.05,
                          max: 0.8,
                          onChanged: (v) => settingsVm.update(
                            s.copyWith(backgroundOpacity: v),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text('应用与更新', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 6),
              LiquidGlassCard(
                enabled: s.liquidGlass,
                child: Column(
                  children: [
                    ListTile(
                      key: const ValueKey(
                        'settings_start_interactive_tour_tile',
                      ),
                      leading: const Icon(Icons.touch_app_outlined),
                      title: const Text('实操交互引导'),
                      subtitle: const Text(
                        '跟随高亮提示点击体验各项功能',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => controller.onboardingService
                          .requestInteractiveTourReplay(),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.auto_awesome_outlined),
                      title: const Text('图文功能导览'),
                      subtitle: const Text(
                        '浏览六大模块完整说明与操作技巧',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const FeatureOnboardingPage(
                            isReplay: true,
                          ),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.system_update_outlined),
                      title: const Text('检查更新'),
                      subtitle: const Text(
                        '当前版本 v${AppUpdateService.fallbackVersionName}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _checkForUpdates(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      key: const ValueKey('settings_whats_new_tile'),
                      leading: const Icon(Icons.new_releases_outlined),
                      title: const Text('更新日志'),
                      subtitle: const Text(
                        '查看 v${AppUpdateService.fallbackVersionName} 更新内容',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => WhatsNewDialog.show(
                        context,
                        entry: ReleaseNotes.current,
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.feedback_outlined),
                      title: const Text('意见反馈'),
                      subtitle: const Text('提建议或反馈问题'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _openFeedback(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      key: const ValueKey('settings_about_app_tile'),
                      leading: const Icon(Icons.info_outline_rounded),
                      title: const Text('关于应用'),
                      subtitle: const Text(
                        '开发者与开源仓库信息',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => AppAboutDialog.show(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _onAvatarTap(
    BuildContext context,
    SettingsViewModel settingsVm,
    AppSettings current, {
    required bool hasAvatar,
  }) async {
    if (!hasAvatar) {
      await _pickAndSaveAvatar(context, settingsVm, current);
      return;
    }
    final scheme = Theme.of(context).colorScheme;
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('从相册更换头像'),
              onTap: () async {
                Navigator.pop(ctx);
                await _pickAndSaveAvatar(context, settingsVm, current);
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_outline_rounded, color: scheme.error),
              title: Text(
                '恢复默认头像',
                style: TextStyle(color: scheme.error),
              ),
              onTap: () async {
                Navigator.pop(ctx);
                await settingsVm.update(current.copyWith(clearAvatar: true));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('已恢复默认头像')),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndSaveAvatar(
    BuildContext context,
    SettingsViewModel settingsVm,
    AppSettings current,
  ) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 256,
        maxHeight: 256,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (bytes.isEmpty) return;
      if (bytes.length > 2 * 1024 * 1024) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('头像图片过大，请选择小于 2MB 的图片')),
          );
        }
        return;
      }
      await settingsVm.update(
        current.copyWith(avatarBase64: base64Encode(bytes)),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('头像已更新')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('上传头像失败: $e')),
        );
      }
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final controller = AppScope.of(context);
    var clearData = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('退出登录'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('确定退出当前账号并返回登录页面吗？'),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: clearData,
                onChanged: (v) => setState(() => clearData = v ?? false),
                title: const Text('同时清空本地缓存的课表、成绩与考试'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('确认退出'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true) {
      await controller.loginViewModel.logout(clearCachedData: clearData);
    }
  }

  Future<void> _checkForUpdates(BuildContext context) async {
    final service = AppScope.of(context).updateService;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('正在检查最新版本...'),
        duration: Duration(seconds: 2),
      ),
    );
    final result = await service.checkForUpdate(force: true);
    if (!context.mounted) return;
    messenger.hideCurrentSnackBar();

    if (result.hasUpdate) {
      await UpdateDialog.show(
        context,
        result: result,
        service: service,
      );
      return;
    }
    if (result.noReleaseYet) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '当前已是最新版本 (v${result.currentVersion.displayName})，仓库暂未发布新版本',
          ),
        ),
      );
      return;
    }
    if (result.errorMessage != null) {
      messenger.showSnackBar(
        SnackBar(content: Text('检查更新失败：${result.errorMessage}')),
      );
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text('当前已是最新版本 (v${result.currentVersion.displayName})'),
      ),
    );
  }

  Future<void> _openFeedback(BuildContext context) async {
    final controller = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final schedule = controller.scheduleViewModel.schedule;
    final semesterHint = schedule.semester.isNotEmpty
        ? '${schedule.semester} · ${schedule.courses.length}个时段'
        : '';

    final sent = await FeedbackDialog.show(
      context,
      service: controller.feedbackService,
      appVersion:
          'v${AppUpdateService.fallbackVersionName}+${AppUpdateService.fallbackVersionCode}',
      semesterHint: semesterHint,
    );

    if (sent == true && context.mounted) {
      messenger.showSnackBar(
        const SnackBar(content: Text('反馈已发送，感谢你的建议！')),
      );
    }
  }
}
