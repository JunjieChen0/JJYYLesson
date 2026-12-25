import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../services/app_update_service.dart';
import '../services/campus_balance_service.dart';
import '../services/campus_pan_client_config.dart';
import '../services/pan_download_service.dart';
import '../services/student_affairs_service.dart';
import '../utils/open_external_link.dart';
import '../widgets/app_about_dialog.dart';
import '../widgets/campus_balance_card.dart';
import '../widgets/donate_action_button.dart';
import '../widgets/feature_search.dart';
import '../widgets/feedback_dialog.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/schedule_poster_sheet.dart';
import '../widgets/sync_diff_sheet.dart';
import 'backup_page.dart';
import 'campus_map_page.dart';
import 'campus_pan_page.dart';
import 'campus_portal_page.dart';
import 'course_selection_page.dart';
import 'custom_courses_page.dart';
import 'donate_page.dart';
import 'empty_classroom_page.dart';
import 'feature_onboarding_page.dart';
import 'library_page.dart';
import 'login_page.dart';
import 'lost_found_page.dart';
import 'peer_schedule_page.dart';
import 'reminder_widget_settings_page.dart';
import 'schedule_fullscreen_page.dart';
import 'school_calendar_page.dart';
import 'semester_report_page.dart';
import 'student_affairs_home_page.dart';
import 'teacher_course_query_page.dart';
import 'teaching_evaluation_page.dart';

/// 每个登录会话复用一个余额服务，保留已建立的 ehall2 会话与 cardWid。
final _balanceServices = Expando<CampusBalanceService>();
final _balanceServiceEpochs = Expando<int>();

class FeaturesPage extends StatelessWidget {
  const FeaturesPage({super.key, this.onOpenSettings});

  /// Switches to the settings tab.
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final settingsVm = controller.settingsViewModel;
    final scheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: settingsVm,
      builder: (context, _) {
        final liquidGlass = settingsVm.settings.liquidGlass;
        final textScale =
            MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.35);
        final unifiedCardHeight = (116.0 * textScale).roundToDouble();
        final tools = <_FeatureToolSpec>[
          _FeatureToolSpec(
            key: const ValueKey('feature_card_map'),
            keywords: '地图 导航 教学楼 宿舍 食堂 map building',
            icon: Icons.map_outlined,
            title: context.l10n.featureMapTitle,
            subtitle: context.l10n.featureMapSubtitle,
            badge: context.l10n.featureMapBadge,
            tint: scheme.primary,
            onTap: () => _openPage(context, const CampusMapPage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_calendar'),
            keywords: '校历 放假 假期 节假日 开学 calendar holiday',
            icon: Icons.calendar_month_outlined,
            title: context.l10n.featureCalendarTitle,
            subtitle: context.l10n.featureCalendarSubtitle,
            badge: context.l10n.featureCalendarBadge,
            tint: scheme.tertiary,
            onTap: () => _openPage(context, const SchoolCalendarPage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_classroom'),
            keywords: '空教室 自习 教室 free empty classroom study room',
            icon: Icons.meeting_room_outlined,
            title: context.l10n.featureClassroomTitle,
            subtitle: context.l10n.featureClassroomSubtitle,
            badge: context.l10n.featureClassroomBadge,
            tint: scheme.secondary,
            onTap: () => _openPage(context, const EmptyClassroomPage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_lost_found'),
            keywords: '失物招领 丢东西 捡到 寻物 lost found',
            icon: Icons.find_in_page_outlined,
            title: context.l10n.featureLostFoundTitle,
            subtitle: context.l10n.featureLostFoundSubtitle,
            badge: context.l10n.featureLostFoundBadge,
            tint: scheme.primary,
            onTap: () => _openPage(context, const LostFoundPage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_peer_schedule'),
            keywords: '好友 同学 共同空闲 约时间 对比课表 friend compare free time',
            icon: Icons.groups_outlined,
            title: context.l10n.featurePeerTitle,
            subtitle: context.l10n.featurePeerSubtitle,
            badge: context.l10n.featurePeerBadge,
            tint: scheme.tertiary,
            onTap: () => _openPage(context, const PeerSchedulePage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_teacher_course'),
            keywords: '教师 老师 开课 蹭课 选课 teacher course',
            icon: Icons.person_search_outlined,
            title: context.l10n.featureTeacherTitle,
            subtitle: context.l10n.featureTeacherSubtitle,
            badge: context.l10n.featureTeacherBadge,
            tint: scheme.primary,
            onTap: () => _openPage(context, const TeacherCourseQueryPage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_selection'),
            keywords: '选课 退课 抢课 轮次 course selection enroll',
            icon: Icons.playlist_add_check_rounded,
            title: context.l10n.featureSelectionTitle,
            subtitle: context.l10n.featureSelectionSubtitle,
            badge: context.l10n.featureSelectionBadge,
            tint: scheme.tertiary,
            onTap: () => _openPage(context, const CourseSelectionPage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_evaluation'),
            keywords: '评教 评课 评价 打分 evaluation rate',
            icon: Icons.rate_review_outlined,
            title: context.l10n.featureEvalTitle,
            subtitle: context.l10n.featureEvalSubtitle,
            badge: context.l10n.featureEvalBadge,
            tint: scheme.secondary,
            onTap: () => _openPage(context, const TeachingEvaluationPage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_library'),
            keywords: '图书馆 借书 还书 找书 馆藏 library book loan',
            icon: Icons.local_library_outlined,
            title: context.l10n.featureLibraryTitle,
            subtitle: context.l10n.featureLibrarySubtitle,
            badge: context.l10n.featureLibraryBadge,
            tint: scheme.tertiary,
            onTap: () => _openPage(context, const LibraryPage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_xg'),
            keywords: '学工 辅导员 请假 销假 资助 奖学金 助学金 综测 评优 '
                'student affairs leave scholarship',
            icon: Icons.badge_outlined,
            title: context.l10n.featureXgTitle,
            subtitle: context.l10n.featureXgSubtitle,
            badge: context.l10n.featureXgBadge,
            tint: scheme.primary,
            onTap: () => PanDownloadService.isSupported
                ? _openPage(context, const StudentAffairsHomePage())
                : openExternalLink(context, StudentAffairsService.entryUri),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_pan'),
            keywords: '云盘 网盘 文件 下载 存储 pan cloud drive file download',
            icon: Icons.cloud_outlined,
            title: context.l10n.featurePanTitle,
            subtitle: context.l10n.featurePanSubtitle,
            badge: context.l10n.featurePanBadge,
            tint: scheme.tertiary,
            onTap: () => PanDownloadService.isSupported
                ? _openPage(context, const CampusPanPage())
                : openExternalLink(context, PanClientConfig.siteUri),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_campus_portal'),
            keywords: '服务 黄页 电话 网站 办事 导航 portal service phone website',
            icon: Icons.travel_explore_outlined,
            title: context.l10n.featurePortalTitle,
            subtitle: context.l10n.featurePortalSubtitle,
            badge: context.l10n.featurePortalBadge,
            tint: scheme.secondary,
            onTap: () => _openPage(context, const CampusPortalPage()),
          ),
        ];

        return Scaffold(
          backgroundColor: liquidGlass ? Colors.transparent : null,
          appBar: AppBar(
            flexibleSpace:
                liquidGlass ? const LiquidGlassAppBarBackground() : null,
            title: Text(context.l10n.featuresTitle),
            actions: [
              IconButton(
                tooltip: context.l10n.featuresGuideTooltip,
                icon: const Icon(Icons.help_outline_rounded),
                onPressed: () => _openPage(
                  context,
                  const FeatureOnboardingPage(isReplay: true),
                ),
              ),
              const DonateActionButton(),
              const AppAboutActionButton(key: ValueKey('about_action_features')),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              FeatureSearch(
                liquidGlass: liquidGlass,
                entries: [
                  for (final tool in tools)
                    FeatureSearchEntry(
                      icon: tool.icon,
                      title: tool.title,
                      location: context.l10n.navFeatures,
                      keywords: tool.keywords,
                      onTap: tool.onTap,
                    ),
                  ..._scheduleMenuEntries(context),
                  ..._settingsEntries(context),
                ],
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListenableBuilder(
                      listenable: controller.loginViewModel,
                      builder: (context, _) {
                        final loginVm = controller.loginViewModel;
                        final epoch = loginVm.sessionEpoch;
                        return CampusBalanceCard(
                          key: const ValueKey('campus_balance_card'),
                          liquidGlass: liquidGlass,
                          isAuthenticated: loginVm.isAuthenticated,
                          isDemoMode: loginVm.isDemoMode,
                          sessionEpoch: epoch,
                          cacheKey: loginVm.lastStudentId,
                          loadDiskCache: loginVm.loadCachedBalances,
                          saveDiskCache: loginVm.saveCachedBalances,
                          onRelogin: () => _openPage(
                            context,
                            const LoginPage(isGate: false),
                          ),
                          onFetchError: (error, stack) {
                            final step =
                                _balanceServices[controller.session]?.lastStep ?? '-';
                            controller.session.log.error(
                              'BALANCE',
                              '余额查询失败 [$step] ${error.runtimeType}: $error',
                              detail: stack.toString(),
                            );
                          },
                          fetch: () async {
                            final service = _balanceServices[controller.session] ??=
                                CampusBalanceService(controller.session);
                            if (_balanceServiceEpochs[controller.session] != epoch) {
                              service.resetSession();
                              _balanceServiceEpochs[controller.session] = epoch;
                            }
                            final balances = await service.fetchBalances(
                              onAuthExpired: loginVm.trySilentIdsRelogin,
                            );
                            await loginVm.persistSessionCookies();
                            return balances;
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 8),
                      child: Text(
                        context.l10n.featuresCommonServices,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      itemCount: tools.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        mainAxisExtent: unifiedCardHeight,
                      ),
                      itemBuilder: (context, index) {
                        final item = tools[index];
                        final card = _FeatureToolCard(
                          key: item.key,
                          icon: item.icon,
                          title: item.title,
                          subtitle: item.subtitle,
                          badge: item.badge,
                          tint: item.tint,
                          liquidGlass: liquidGlass,
                          onTap: item.onTap,
                        );
                        return index == 0
                            ? KeyedSubtree(
                                key: controller.tourAnchors.featuresFirstToolKey,
                                child: card,
                              )
                            : card;
                      },
                    ),
                    const SizedBox(height: 16),
                    LiquidGlassCard(
                      enabled: liquidGlass,
                      child: ListTile(
                        leading: Icon(Icons.lightbulb_outline, color: scheme.primary),
                        title: Text(context.l10n.featuresWantNew),
                        subtitle: Text(context.l10n.featuresWantNewSubtitle),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _openFeedback(context),
                      ),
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

  /// Same actions as the menu at the top right of the schedule.
  List<FeatureSearchEntry> _scheduleMenuEntries(BuildContext context) {
    final l10n = context.l10n;
    final controller = AppScope.of(context);
    FeatureSearchEntry entry(
      IconData icon,
      String title,
      String keywords,
      VoidCallback onTap,
    ) =>
        FeatureSearchEntry(
          icon: icon,
          title: title,
          location: l10n.featureSearchInScheduleMenu,
          keywords: keywords,
          onTap: onTap,
        );
    return [
      entry(
        Icons.edit_calendar_outlined,
        l10n.scheduleMenuCustom,
        '自定义课程 添加课程 加课 调课 停课 custom course add reschedule',
        () => _openPage(context, const CustomCoursesPage()),
      ),
      entry(
        Icons.fullscreen_rounded,
        l10n.scheduleMenuFullscreen,
        '全屏 横屏 大图 fullscreen',
        () => _openPage(context, const ScheduleFullscreenPage()),
      ),
      entry(
        Icons.image_outlined,
        l10n.scheduleMenuPoster,
        '海报 分享课表 截图 壁纸 图片 poster wallpaper share image',
        () => SchedulePosterSheet.show(
          context,
          selectedWeek: controller.scheduleViewModel.selectedWeek,
        ),
      ),
      entry(
        Icons.auto_graph_rounded,
        l10n.scheduleMenuSemesterReport,
        '学期报告 总结 统计 semester report summary',
        () => _openPage(context, const SemesterReportPage()),
      ),
      entry(
        Icons.notifications_active_outlined,
        l10n.scheduleMenuDiffHistory,
        '变动 变化 历史 新成绩 新考试 change history',
        () => SyncDiffSheet.show(
          context,
          history: controller.loginViewModel.diffHistory,
          onClearHistory: controller.loginViewModel.clearDiffHistory,
        ),
      ),
      entry(
        Icons.school_outlined,
        l10n.scheduleMenuSync,
        '同步 刷新 更新课表 导入 登录 sync refresh import login',
        () => _openPage(context, const LoginPage(isGate: false)),
      ),
    ];
  }

  List<FeatureSearchEntry> _settingsEntries(BuildContext context) {
    final l10n = context.l10n;
    FeatureSearchEntry entry(
      IconData icon,
      String title,
      String keywords,
      VoidCallback onTap,
    ) =>
        FeatureSearchEntry(
          icon: icon,
          title: title,
          location: l10n.featureSearchInSettings,
          keywords: keywords,
          onTap: onTap,
        );
    return [
      entry(
        Icons.sync_rounded,
        l10n.settingsSyncBackup,
        '备份 恢复 导出 日历 云备份 webdav ics backup restore export',
        () => _openPage(context, const BackupPage()),
      ),
      entry(
        Icons.widgets_outlined,
        l10n.settingsWidgetsReminders,
        '小组件 桌面卡片 上课提醒 通知 闹钟 静音 widget reminder notification',
        () => _openPage(context, const ReminderWidgetSettingsPage()),
      ),
      if (onOpenSettings case final openSettings?)
        entry(
          Icons.palette_outlined,
          l10n.settingsTitle,
          '换主题 颜色 配色 深色模式 夜间 背景图片 液态玻璃 语言 英文 开学日期 '
          '周数 头像 退出登录 检查更新 更新日志 '
          'theme color dark mode background glass language logout update',
          openSettings,
        ),
      entry(
        Icons.auto_awesome_outlined,
        l10n.settingsFeatureGuide,
        '功能介绍 教程 使用说明 帮助 怎么用 guide tutorial help',
        () => _openPage(context, const FeatureOnboardingPage(isReplay: true)),
      ),
      entry(
        Icons.feedback_outlined,
        l10n.settingsFeedback,
        '反馈 建议 问题 报错 bug feedback suggestion',
        () => _openFeedback(context),
      ),
      entry(
        Icons.favorite_rounded,
        l10n.donateTitle,
        '打赏 赞赏 捐赠 donate tip',
        () => openDonatePage(context),
      ),
      entry(
        Icons.info_outline_rounded,
        l10n.settingsAbout,
        '关于 版本 作者 开源 联系 about version author contact',
        () => AppAboutDialog.show(context),
      ),
    ];
  }

  void _openPage(BuildContext context, Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => page),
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
        SnackBar(content: Text(context.l10n.featuresFeedbackSent)),
      );
    }
  }
}

class _FeatureToolSpec {
  const _FeatureToolSpec({
    required this.key,
    required this.keywords,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.tint,
    required this.onTap,
  });

  final Key key;
  final String keywords;
  final IconData icon;
  final String title;
  final String subtitle;
  final String badge;
  final Color tint;
  final VoidCallback onTap;
}

class _FeatureToolCard extends StatelessWidget {
  const _FeatureToolCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.tint,
    required this.liquidGlass,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String badge;
  final Color tint;
  final bool liquidGlass;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LiquidGlassCard(
      enabled: liquidGlass,
      borderRadius: 18,
      blurSigma: 18,
      accentColor: tint,
      cardColor: scheme.surfaceContainerLow,
      cardShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      margin: EdgeInsets.zero,
      child: SizedBox.expand(
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: tint.withValues(alpha: 0.14),
                      foregroundColor: tint,
                      child: Icon(icon, size: 19),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: tint.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            badge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: tint,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 2),
                Expanded(
                  child: Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.25,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
