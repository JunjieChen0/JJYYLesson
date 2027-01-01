import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/student_affairs_models.dart';
import '../repositories/feature_search_repository.dart';
import '../services/app_update_service.dart';
import '../services/campus_balance_service.dart';
import '../services/campus_pan_client_config.dart';
import '../services/consulting_service.dart';
import '../services/dorm_power_service.dart';
import '../services/njust_session.dart';
import '../services/pan_download_service.dart';
import '../services/school_site.dart';
import '../services/student_affairs_client.dart';
import '../services/student_affairs_service.dart';
import '../utils/open_external_link.dart';
import '../widgets/app_about_dialog.dart';
import '../widgets/campus_balance_card.dart';
import '../widgets/donate_action_button.dart';
import '../widgets/dorm_power_row.dart';
import '../widgets/exam_overview_card.dart';
import '../widgets/feature_search.dart';
import '../widgets/feedback_dialog.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/reorderable_card_grid.dart';
import '../widgets/schedule_poster_sheet.dart';
import '../widgets/sync_diff_sheet.dart';
import 'agenda_page.dart';
import 'backup_page.dart';
import 'campus_map_page.dart';
import 'campus_pan_page.dart';
import 'campus_portal_page.dart';
import 'course_selection_page.dart';
import 'consulting_page.dart';
import 'custom_courses_page.dart';
import 'donate_page.dart';
import 'dorm_power_page.dart';
import 'empty_classroom_page.dart';
import 'exams_page.dart';
import 'feature_onboarding_page.dart';
import 'innovation_page.dart';
import 'jobs_page.dart';
import 'lab_page.dart';
import 'library_page.dart';
import 'login_page.dart';
import 'lost_found_page.dart';
import 'peer_schedule_page.dart';
import 'public_site_page.dart';
import 'reminder_widget_settings_page.dart';
import 'schedule_fullscreen_page.dart';
import 'school_calendar_page.dart';
import 'semester_report_page.dart';
import 'student_affairs_home_page.dart';
import 'student_notice_pages.dart';
import 'teacher_course_query_page.dart';
import 'teaching_evaluation_page.dart';
import 'tutors_page.dart';

/// 每个登录会话复用一个余额服务，保留已建立的 ehall2 会话与 cardWid。
final _balanceServices = Expando<CampusBalanceService>();
final _balanceServiceEpochs = Expando<int>();

/// The cards row by row, until the user arranges them.
const _defaultToolOrder = [
  'feature_card_xg',
  'feature_card_selection',
  'feature_card_lab',
  'feature_card_innovation',
  'feature_card_consulting',
  'feature_card_notices',
  'feature_card_tutors',
  'feature_card_agenda',
  'feature_card_widgets',
  'feature_card_classroom',
  'feature_card_teacher_course',
  'feature_card_peer_schedule',
  'feature_card_evaluation',
  'feature_card_pan',
  'feature_card_lost_found',
  _mapToolId,
  'feature_card_calendar',
  'feature_card_library',
  'feature_card_jobs',
  'feature_card_campus_portal',
];
const _mapToolId = 'feature_card_map';

/// The user's order. Cards added to the app since then go to their default
/// place.
List<String> _arrangeTools(Iterable<String> kept) {
  final order = {...kept}.toList();
  for (final (index, id) in _defaultToolOrder.indexed) {
    if (!order.contains(id)) order.insert(min(index, order.length), id);
  }
  return order;
}

class FeaturesPage extends StatefulWidget {
  const FeaturesPage({
    super.key,
    this.onOpenSettings,
    this.onOpenScores,
    this.createXgClient = StudentAffairsClient.new,
  });

  /// Switches to the settings tab.
  final VoidCallback? onOpenSettings;

  /// Switches to a part of the grades tab, see [ScoresPage.tab].
  final ValueChanged<int>? onOpenScores;

  /// Replaced in tests.
  final StudentAffairsClient Function(NjustSession session) createXgClient;

  @override
  State<FeaturesPage> createState() => _FeaturesPageState();
}

class _FeaturesPageState extends State<FeaturesPage> {
  static const _repository = FeatureSearchRepository();
  static const _xgFunctionsMaxAge = Duration(days: 1);

  List<XgFunction> _xgFunctions = const [];
  bool _refreshingXg = false;

  /// Shows the functions kept on the phone, and asks the school for them when
  /// there are none yet or they are old.
  Future<void> _loadXgFunctions() async {
    final controller = AppScope.of(context);
    final loginVm = controller.loginViewModel;
    final studentId = loginVm.lastStudentId;
    if (!PanDownloadService.isSupported || loginVm.isDemoMode) return;
    final saved = await _repository.loadXgFunctions(studentId);
    if (!mounted) return;
    setState(() => _xgFunctions = saved?.functions ?? const []);
    final isFresh = saved != null &&
        DateTime.now().difference(saved.savedAt) < _xgFunctionsMaxAge;
    if (isFresh || _refreshingXg || !loginVm.hasSessionCookies) return;

    _refreshingXg = true;
    final client = widget.createXgClient(controller.session);
    try {
      final groups = await loginVm.runWithAutoRelogin(client.loadFunctions);
      await _repository.saveXgFunctions(studentId, groups);
      final updated = await _repository.loadXgFunctions(studentId);
      if (mounted && updated != null) {
        setState(() => _xgFunctions = updated.functions);
      }
    } catch (e) {
      // The search works without them; opening the system shows the reason.
      controller.session.log.error('XG', '学工功能列表更新失败 ${e.runtimeType}');
    } finally {
      _refreshingXg = false;
      client.close();
    }
  }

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
        final unifiedCardHeight = (122.0 * textScale).roundToDouble();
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
            key: const ValueKey('feature_card_agenda'),
            keywords: '日程 待办 任务 作业 截止 提醒 闹钟 备忘 DDL '
                'agenda todo task deadline reminder',
            icon: Icons.checklist_rounded,
            title: context.l10n.featureAgendaTitle,
            subtitle: context.l10n.featureAgendaSubtitle,
            badge: context.l10n.featureAgendaBadge,
            tint: scheme.secondary,
            onTap: () => AgendaPage.open(context),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_widgets'),
            keywords: '小组件 桌面卡片 上课提醒 考试提醒 通知 闹钟 静音 '
                'widget reminder notification',
            icon: Icons.widgets_outlined,
            title: context.l10n.featureWidgetsTitle,
            subtitle: context.l10n.featureWidgetsSubtitle,
            badge: context.l10n.featureWidgetsBadge,
            tint: scheme.tertiary,
            onTap: () => _openPage(context, const ReminderWidgetSettingsPage()),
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
            key: const ValueKey('feature_card_jobs'),
            keywords: '就业 招聘 求职 实习 宣讲会 双选会 岗位 工作 '
                'job career recruit internship',
            icon: Icons.work_outline_rounded,
            title: context.l10n.featureJobsTitle,
            subtitle: context.l10n.featureJobsSubtitle,
            badge: context.l10n.featureJobsBadge,
            tint: scheme.primary,
            onTap: () => JobsPage.open(context),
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
            key: const ValueKey('feature_card_lab'),
            keywords: '实验 实验课 实验课表 实验成绩 实验室 预约 lab experiment',
            icon: Icons.science_outlined,
            title: context.l10n.featureLabTitle,
            subtitle: context.l10n.featureLabSubtitle,
            badge: context.l10n.featureLabBadge,
            tint: scheme.secondary,
            onTap: () => PanDownloadService.isSupported
                ? _openPage(context, const LabPage())
                : openExternalLink(context, SchoolSite.lab.browserUri),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_innovation'),
            keywords: '大学生创新创业训练计划管理系统 大创 科研训练 创新 创业 选题 立项 '
                '中期 结题 '
                'innovation project',
            icon: Icons.lightbulb_outline_rounded,
            title: context.l10n.featureInnovationTitle,
            subtitle: context.l10n.featureInnovationSubtitle,
            badge: context.l10n.featureInnovationBadge,
            tint: scheme.primary,
            onTap: () => PanDownloadService.isSupported
                ? _openPage(context, const InnovationPage())
                : openExternalLink(context, SchoolSite.innovation.browserUri),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_consulting'),
            keywords: '师生服务平台 咨询 建议 投诉 表扬 提问 反馈 部门 回复 '
                'ask question complaint suggestion',
            icon: Icons.forum_outlined,
            title: context.l10n.featureConsultingTitle,
            subtitle: context.l10n.featureConsultingSubtitle,
            badge: context.l10n.featureConsultingBadge,
            tint: scheme.secondary,
            onTap: () => PanDownloadService.isSupported
                ? _openPage(context, const ConsultingPage())
                : openExternalLink(context, ConsultingService.siteUri),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_notices'),
            keywords: '教务处 教务通知 学生通知 教师通知 公告 新闻 学院动态 '
                'notice news announcement',
            icon: Icons.campaign_outlined,
            title: context.l10n.featureNoticesTitle,
            subtitle: context.l10n.featureNoticesSubtitle,
            badge: context.l10n.featureNoticesBadge,
            tint: scheme.tertiary,
            onTap: () => PublicSitePage.openNotices(context),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_tutors'),
            keywords: '导师 研究生 博导 硕导 保研 考研 研究方向 教师主页 老师 '
                'supervisor tutor graduate professor',
            icon: Icons.school_outlined,
            title: context.l10n.featureTutorsTitle,
            subtitle: context.l10n.featureTutorsSubtitle,
            badge: context.l10n.featureTutorsBadge,
            tint: scheme.primary,
            onTap: () => TutorsPage.open(context),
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
        final toolById = {for (final tool in tools) tool.key.value: tool};
        final toolIds = _arrangeTools(
          settingsVm.settings.toolOrder.where(toolById.containsKey),
        );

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
                  FeatureSearchEntry(
                    icon: Icons.event_note_outlined,
                    title: context.l10n.navExams,
                    location: context.l10n.navFeatures,
                    keywords: '考试 倒计时 考场 座位 exam countdown room seat',
                    onTap: () => ExamsPage.open(context),
                  ),
                  for (final tool in toolIds.map((id) => toolById[id]!))
                    FeatureSearchEntry(
                      icon: tool.icon,
                      title: tool.title,
                      location: context.l10n.navFeatures,
                      keywords: '${tool.subtitle} ${tool.keywords}',
                      onTap: tool.onTap,
                    ),
                  FeatureSearchEntry(
                    icon: Icons.groups_outlined,
                    title: context.l10n.studyRoomTitle,
                    location: '${context.l10n.navFeatures} › '
                        '${context.l10n.featureLibraryTitle}',
                    keywords: '研讨室 研习室 研修小间 讨论室 图书馆 预约 '
                        'study discussion room booking',
                    onTap: () => PublicSitePage.openStudyRooms(context),
                  ),
                  if (DormPowerService.isSupported)
                    FeatureSearchEntry(
                      icon: Icons.bolt_outlined,
                      title: context.l10n.dormPower,
                      location: context.l10n.navFeatures,
                      keywords: '电费 电量 宿舍 寝室 充值 electricity power dorm',
                      onTap: () => _openPage(context, const DormPowerPage()),
                    ),
                  ..._xgEntries(context),
                  ..._scoresEntries(context),
                  ..._scheduleMenuEntries(context),
                  ..._settingsEntries(context),
                  ...portalSearchEntries(context),
                ],
                onStart: _loadXgFunctions,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    KeyedSubtree(
                      key: controller.tourAnchors.featuresExamsCardKey,
                      child: ExamOverviewCard(
                        key: const ValueKey('exam_overview_card'),
                        liquidGlass: liquidGlass,
                        onTap: () => ExamsPage.open(context),
                      ),
                    ),
                    const SizedBox(height: 12),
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
                          footer: DormPowerService.isSupported &&
                                  loginVm.isAuthenticated
                              ? DormPowerRow(
                                  studentId: loginVm.lastStudentId,
                                  isDemo: loginVm.isDemoMode,
                                )
                              : null,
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
                      child: Row(
                        children: [
                          Text(
                            context.l10n.featuresCommonServices,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              context.l10n.featuresReorderHint,
                              textAlign: TextAlign.end,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ),
                        ],
                      ),
                    ),
                    ReorderableCardGrid(
                      ids: toolIds,
                      itemExtent: unifiedCardHeight,
                      anchors: {
                        _mapToolId: controller.tourAnchors.featuresMapCardKey,
                      },
                      onReordered: (ids) => settingsVm.update(
                        settingsVm.settings.copyWith(toolOrder: ids),
                      ),
                      itemBuilder: (context, id) {
                        final item = toolById[id]!;
                        return _FeatureToolCard(
                          key: item.key,
                          icon: item.icon,
                          title: item.title,
                          subtitle: item.subtitle,
                          badge: item.badge,
                          tint: item.tint,
                          liquidGlass: liquidGlass,
                          onTap: item.onTap,
                        );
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

  /// Pages inside the student affairs system.
  List<FeatureSearchEntry> _xgEntries(BuildContext context) {
    if (!PanDownloadService.isSupported) return const [];
    final l10n = context.l10n;
    final session = AppScope.of(context).session;
    final location = '${l10n.navFeatures} › ${l10n.featureXgTitle}';
    Future<void> openWith(
      Future<void> Function(StudentAffairsClient client) open,
    ) async {
      final client = widget.createXgClient(session);
      try {
        await open(client);
      } finally {
        client.close();
      }
    }

    return [
      FeatureSearchEntry(
        icon: Icons.campaign_outlined,
        title: l10n.xgNotices,
        location: location,
        keywords: '学工 通知 公告 消息 notice',
        onTap: () => openWith(
          (client) => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => StudentNoticesPage(client: client),
            ),
          ),
        ),
      ),
      for (final function in _xgFunctions)
        FeatureSearchEntry(
          icon: xgFunctionIcon(function.url),
          title: function.name,
          location: location,
          keywords: '',
          onTap: () => openWith(
            (client) => openXgFunction(
              context,
              client,
              title: function.name,
              url: function.url,
            ),
          ),
        ),
    ];
  }

  List<FeatureSearchEntry> _scoresEntries(BuildContext context) {
    final openScores = widget.onOpenScores;
    if (openScores == null) return const [];
    final l10n = context.l10n;
    return [
      for (final (tab, icon, title, keywords) in [
        (0, Icons.analytics_outlined, l10n.scoresTabCourses, '成绩 绩点 均分 grades gpa'),
        (3, Icons.account_tree_outlined, l10n.scoresTabPlan, '培养计划 执行计划 必修 选修 毕业 学分 课程性质 degree plan'),
        (1, Icons.translate_rounded, l10n.scoresTabCet, '英语 四级 六级 等级考试 cet english'),
        (2, Icons.workspace_premium_outlined, l10n.scoresTabTranscript, '二课 第二课堂 素质 transcript'),
      ])
        FeatureSearchEntry(
          icon: icon,
          title: title,
          location: l10n.navScores,
          keywords: keywords,
          onTap: () => openScores(tab),
        ),
    ];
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
      if (widget.onOpenSettings case final openSettings?)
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

  final ValueKey<String> key;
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
