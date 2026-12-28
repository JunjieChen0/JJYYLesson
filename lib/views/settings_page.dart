import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../app/app_scope.dart';
import '../data/course_color_sets.dart';
import '../data/release_notes.dart';
import '../l10n/l10n.dart';
import '../models/app_settings.dart';
import '../models/schedule_result.dart';
import '../services/app_update_service.dart';
import '../services/relay_client.dart';
import '../viewmodels/settings_view_model.dart';
import '../widgets/app_about_dialog.dart';
import '../widgets/app_background.dart';
import '../widgets/background_opacity_slider.dart';
import '../widgets/donate_action_button.dart';
import '../widgets/feedback_dialog.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/local_background_image.dart';
import '../widgets/network_mode_sheet.dart';
import '../widgets/update_dialog.dart';
import '../widgets/whats_new_dialog.dart';
import 'backup_page.dart';
import 'diagnostic_page.dart';
import 'donate_page.dart';
import 'feature_onboarding_page.dart';
import 'reminder_widget_settings_page.dart';
import 'web_import_page.dart';

/// The groups of the settings page, with the words that find them.
enum _SettingsGroup {
  account(
    '账号 登录 退出 学号 头像 教务同步 备份 恢复 导入 导出 日历 坚果云 '
    '桌面小组件 卡片 上课提醒 考试提醒 通知 闹钟 后台 实况 account sign '
    'out avatar sync backup restore import export calendar webdav '
    'widget reminder notification alarm background live '
    '网络通道 校外 校园网 直连 webvpn vpn network route proxy',
  ),
  semester(
    '学期 开学 第一周 周数 校历 semester start week',
  ),
  language(
    '语言 中文 英文 language chinese english',
  ),
  theme(
    '主题 外观 深色 暗色 夜间 浅色 亮色 配色 颜色 液态玻璃 课表行高 '
    '格子 一屏显示 标准 紧凑 宽松 fit screen standard comfortable theme appearance dark light color liquid glass row '
    'height compact',
  ),
  background(
    '背景 图片 壁纸 不透明 透明度 background picture wallpaper opacity',
  ),
  app(
    '应用 引导 导览 新手 检查更新 版本 更新日志 意见反馈 问题 关于 开源 '
    '隐私 app tour guide update version changelog release notes feedback about '
    'privacy',
  );

  const _SettingsGroup(this.keywords);

  /// Words that are not all on the page, in both languages; never shown.
  final String keywords;

  String title(AppLocalizations l10n) => switch (this) {
        account => l10n.settingsSectionAccount,
        semester => l10n.settingsSectionSemester,
        language => l10n.settingsSectionLanguage,
        theme => l10n.settingsSectionTheme,
        background => l10n.settingsSectionBackground,
        app => l10n.settingsSectionApp,
      };
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Whether every word searched for occurs in [group].
  bool _shows(_SettingsGroup group) {
    final text = '${group.title(context.l10n)} ${group.keywords}'.toLowerCase();
    return _search.text
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .every(text.contains);
  }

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
        // False too when the saved picture is gone, e.g. after a restore.
        final hasBackground =
            s.backgroundImagePath != null && AppBackground.isActive(context);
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
            title: Text(context.l10n.settingsTitle),
            actions: const [
              DonateActionButton(),
              AppAboutActionButton(key: ValueKey('about_action_settings')),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              TextField(
                key: const ValueKey('settings_search'),
                controller: _search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: context.l10n.settingsSearchHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: context.l10n.panClose,
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => setState(_search.clear),
                        ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 14),
              if (_shows(_SettingsGroup.account)) ...[
              Text(context.l10n.settingsSectionAccount, style: Theme.of(context).textTheme.titleSmall),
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
                        message: avatarBytes != null ? context.l10n.settingsChangeAvatar : context.l10n.settingsUploadAvatar,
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
                            isImportOnlyWeb
                                ? context.l10n.webImportSettingsTitle
                                : loginVm.isDemoMode
                                ? context.l10n.settingsDemoModeTitle
                                : (loginVm.lastStudentId.isNotEmpty
                                    ? context.l10n.settingsStudentId(loginVm.lastStudentId)
                                    : context.l10n.settingsLoggedIn),
                            maxLines: 1,
                          ),
                        ),
                      ),
                      subtitle: Text(
                        loginVm.isDemoMode
                            ? context.l10n.settingsDemoModeSubtitle
                            : (avatarBytes != null ? context.l10n.settingsAvatarTapToChange : context.l10n.settingsAvatarTapToUpload),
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
                          if (isImportOnlyWeb) {
                            Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => const WebImportPage(isGate: false),
                              ),
                            );
                          } else if (loginVm.isDemoMode) {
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
                          isImportOnlyWeb ? context.l10n.webImportAgain : loginVm.isDemoMode ? context.l10n.settingsExitDemo : context.l10n.settingsLogout,
                          style: TextStyle(
                            color: isImportOnlyWeb
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ),
                    if (!isWebRelay) ...[
                      const Divider(height: 1),
                      const NetworkModeTile(),
                    ],
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.sync_rounded),
                      title: Text(context.l10n.settingsSyncBackup),
                      subtitle: Text(
                        context.l10n.settingsSyncBackupSubtitle,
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
                        title: Text(context.l10n.settingsWidgetsReminders),
                        subtitle: Text(
                          context.l10n.settingsWidgetsRemindersSubtitle,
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
              ],
              if (_search.text.trim().isEmpty) ...const [
                _DonateCard(),
                SizedBox(height: 14),
              ],
              if (_shows(_SettingsGroup.semester)) ...[
              Text(context.l10n.settingsSectionSemester, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 6),
              LiquidGlassCard(
                enabled: s.liquidGlass,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.today_outlined),
                      title: Text(context.l10n.settingsSemesterStart),
                      subtitle: Text(
                        '${dateFmt.format(effectiveStart)} '
                        '(${s.semesterStartDate != null ? context.l10n.settingsManualSet : context.l10n.settingsAutoMatched})',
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
                              child: Text(context.l10n.settingsRestoreAuto),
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
                      title: Text(context.l10n.settingsTotalWeeks(s.totalWeeks)),
                      subtitle: Slider(
                        value: s.totalWeeks.toDouble(),
                        min: 12,
                        max: 25,
                        divisions: 13,
                        label: context.l10n.settingsWeeksShort(s.totalWeeks),
                        onChanged: (v) {
                          settingsVm.update(s.copyWith(totalWeeks: v.round()));
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ],
              if (_shows(_SettingsGroup.language)) ...[
              Text(
                context.l10n.settingsSectionLanguage,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 6),
              LiquidGlassCard(
                enabled: s.liquidGlass,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<AppLanguage>(
                      key: const ValueKey('language_selector'),
                      showSelectedIcon: false,
                      style: SegmentedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        visualDensity: VisualDensity.compact,
                      ),
                      segments: [
                        for (final (lang, label) in [
                          (AppLanguage.system, context.l10n.languageSystem),
                          (AppLanguage.zh, context.l10n.languageZh),
                          (AppLanguage.en, context.l10n.languageEn),
                        ])
                          ButtonSegment(
                            value: lang,
                            label: Text(label, maxLines: 1, softWrap: false),
                          ),
                      ],
                      selected: {s.language},
                      onSelectionChanged: (v) => settingsVm.setLanguage(v.first),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              ],
              if (_shows(_SettingsGroup.theme)) ...[
              Text(context.l10n.settingsSectionTheme, style: Theme.of(context).textTheme.titleSmall),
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
                          segments: [
                            ButtonSegment(
                              value: ThemeMode.system,
                              label: Text(
                                context.l10n.themeSystem,
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              label: Text(
                                context.l10n.themeLight,
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              label: Text(
                                context.l10n.themeDark,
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
                        context.l10n.settingsCourseColorScheme,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 8),
                      PopupMenuButton<String>(
                        key: const ValueKey('color_set_dropdown'),
                        tooltip: context.l10n.settingsSwitchColorScheme,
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
                      const SizedBox(height: 14),
                      Text(
                        context.l10n.settingsRowHeight,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          for (final mode in ScheduleRowHeightMode.values)
                            ChoiceChip(
                              key: ValueKey('row_height_${mode.id}'),
                              showCheckmark: false,
                              label: Text(mode.label),
                              selected: s.rowHeightMode == mode,
                              onSelected: (_) => settingsVm.update(
                                s.copyWith(rowHeightMode: mode),
                              ),
                            ),
                        ],
                      ),
                      const Divider(height: 22),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        secondary: Icon(
                          Icons.blur_on_rounded,
                          color: scheme.primary,
                        ),
                        title: Text(context.l10n.settingsLiquidGlass),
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
              ],
              if (_shows(_SettingsGroup.background)) ...[
              Text(context.l10n.settingsSectionBackground, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 6),
              LiquidGlassCard(
                enabled: s.liquidGlass,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.wallpaper_outlined),
                      title: Text(context.l10n.settingsChooseBackground),
                      subtitle: Text(
                        hasBackground
                            ? context.l10n.settingsBackgroundSet
                            : context.l10n.settingsNotSet,
                      ),
                      trailing: hasBackground
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () => _clearBackground(settingsVm),
                            )
                          : null,
                      onTap: () => _pickBackground(context, settingsVm),
                    ),
                    if (hasBackground)
                      BackgroundOpacitySlider(
                        value: s.backgroundOpacity,
                        onConfirm: (v) => settingsVm.update(
                          s.copyWith(backgroundOpacity: v),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ],
              if (_shows(_SettingsGroup.app)) ...[
              Text(context.l10n.settingsSectionApp, style: Theme.of(context).textTheme.titleSmall),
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
                      title: Text(context.l10n.settingsInteractiveTour),
                      subtitle: Text(
                        context.l10n.settingsInteractiveTourSubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        // The tour points at settings a search may hide.
                        setState(_search.clear);
                        controller.onboardingService
                            .requestInteractiveTourReplay();
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.auto_awesome_outlined),
                      title: Text(context.l10n.settingsFeatureGuide),
                      subtitle: Text(
                        context.l10n.settingsFeatureGuideSubtitle,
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
                    // Web pages update by themselves; this offers an APK.
                    if (!kIsWeb) ...[
                      ListTile(
                        leading: const Icon(Icons.system_update_outlined),
                        title: Text(context.l10n.settingsCheckUpdate),
                        subtitle: Text(
                          context.l10n.settingsCurrentVersion(AppUpdateService.fallbackVersionName),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _checkForUpdates(context),
                      ),
                      const Divider(height: 1),
                    ],
                    ListTile(
                      key: const ValueKey('settings_whats_new_tile'),
                      leading: const Icon(Icons.new_releases_outlined),
                      title: Text(context.l10n.settingsChangelog),
                      subtitle: Text(
                        context.l10n.settingsChangelogSubtitle(AppUpdateService.fallbackVersionName),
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
                      title: Text(context.l10n.settingsFeedback),
                      subtitle: Text(context.l10n.settingsFeedbackSubtitle),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _openFeedback(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      key: const ValueKey('settings_diagnostic_tile'),
                      leading: const Icon(Icons.receipt_long_outlined),
                      title: Text(context.l10n.diag0),
                      subtitle: Text(context.l10n.settingsDiagnosticSubtitle),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const DiagnosticPage(),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      key: const ValueKey('settings_about_app_tile'),
                      leading: const Icon(Icons.info_outline_rounded),
                      title: Text(context.l10n.settingsAbout),
                      subtitle: Text(
                        context.l10n.settingsAboutSubtitle,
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
              if (!_SettingsGroup.values.any(_shows))
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    context.l10n.settingsSearchEmpty,
                    textAlign: TextAlign.center,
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
              title: Text(context.l10n.settingsAvatarFromGallery),
              onTap: () async {
                Navigator.pop(ctx);
                await _pickAndSaveAvatar(context, settingsVm, current);
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_outline_rounded, color: scheme.error),
              title: Text(
                context.l10n.settingsResetAvatar,
                style: TextStyle(color: scheme.error),
              ),
              onTap: () async {
                Navigator.pop(ctx);
                await settingsVm.update(current.copyWith(clearAvatar: true));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(context.l10n.settingsAvatarResetDone)),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickBackground(
    BuildContext context,
    SettingsViewModel settingsVm,
  ) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1440,
        maxHeight: 2560,
        imageQuality: 85,
      );
      if (picked == null) return;
      final path = await saveBackgroundImage(
        await picked.readAsBytes(),
        replacing: settingsVm.settings.backgroundImagePath,
      );
      await settingsVm.update(
        settingsVm.settings.copyWith(backgroundImagePath: path),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.settingsBackgroundFailed)),
        );
      }
    }
  }

  Future<void> _clearBackground(SettingsViewModel settingsVm) async {
    final path = settingsVm.settings.backgroundImagePath;
    await settingsVm.update(
      settingsVm.settings.copyWith(clearBackgroundImage: true),
    );
    if (path != null) await deleteBackgroundImage(path);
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
            SnackBar(content: Text(context.l10n.settingsAvatarTooLarge)),
          );
        }
        return;
      }
      await settingsVm.update(
        current.copyWith(avatarBase64: base64Encode(bytes)),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.settingsAvatarUpdated)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.settingsAvatarUploadFailed('$e'))),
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
          title: Text(context.l10n.settingsLogout),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.l10n.settingsLogoutConfirm),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: clearData,
                onChanged: (v) => setState(() => clearData = v ?? false),
                title: Text(context.l10n.settingsLogoutClearCache),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(context.l10n.settingsConfirmLogout),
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
      SnackBar(
        content: Text(context.l10n.settingsCheckingUpdate),
        duration: const Duration(seconds: 2),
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
            context.l10n.settingsUpToDateNoRelease(result.currentVersion.displayName),
          ),
        ),
      );
      return;
    }
    if (result.errorMessage != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(context.l10n.settingsUpdateCheckFailed('${result.errorMessage}'))),
      );
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(context.l10n.settingsUpToDate(result.currentVersion.displayName)),
      ),
    );
  }

  Future<void> _openFeedback(BuildContext context) async {
    final controller = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final schedule = controller.scheduleViewModel.schedule;
    final semesterHint = schedule.semester.isNotEmpty
        ? '${schedule.semester} · ${context.l10n.scheduleSlotCount(schedule.courses.length)}'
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
        SnackBar(content: Text(context.l10n.settingsFeedbackSent)),
      );
    }
  }
}

class _DonateCard extends StatelessWidget {
  const _DonateCard();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: scheme.primaryContainer,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        key: const ValueKey('settings_donate_tile'),
        textColor: scheme.onPrimaryContainer,
        iconColor: scheme.onPrimaryContainer,
        leading: const Icon(Icons.favorite_rounded, color: Color(0xFFE5484D)),
        title: Text(
          context.l10n.donateTitle,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(context.l10n.donateSubtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => openDonatePage(context),
      ),
    );
  }
}
