import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../services/app_update_service.dart';
import '../widgets/app_about_dialog.dart';
import '../widgets/feedback_dialog.dart';
import '../widgets/liquid_glass.dart';
import 'campus_map_page.dart';
import 'campus_portal_page.dart';
import 'empty_classroom_page.dart';
import 'feature_onboarding_page.dart';
import 'library_page.dart';
import 'lost_found_page.dart';
import 'peer_schedule_page.dart';
import 'school_calendar_page.dart';
import 'teacher_course_query_page.dart';

class FeaturesPage extends StatelessWidget {
  const FeaturesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final settingsVm = controller.settingsViewModel;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
            icon: Icons.map_outlined,
            title: '校园地图',
            subtitle: '南京 / 江阴双校区矢量导览',
            badge: '双校区',
            tint: scheme.primary,
            onTap: () => _openPage(context, const CampusMapPage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_calendar'),
            icon: Icons.calendar_month_outlined,
            title: '校历查询',
            subtitle: '月历周历与教务校历同步',
            badge: '教务同步',
            tint: scheme.tertiary,
            onTap: () => _openPage(context, const SchoolCalendarPage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_classroom'),
            icon: Icons.meeting_room_outlined,
            title: '空教室查询',
            subtitle: '按校区教学楼查实时空教室',
            badge: '实时查询',
            tint: scheme.secondary,
            onTap: () => _openPage(context, const EmptyClassroomPage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_lost_found'),
            icon: Icons.find_in_page_outlined,
            title: '失物招领',
            subtitle: '智慧理工招领与寻物实时查',
            badge: '智慧理工',
            tint: scheme.primary,
            onTap: () => _openPage(context, const LostFoundPage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_peer_schedule'),
            icon: Icons.groups_outlined,
            title: '好友空闲对比',
            subtitle: '二维码扫码或口令查共同空闲',
            badge: '约课自习',
            tint: scheme.tertiary,
            onTap: () => _openPage(context, const PeerSchedulePage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_teacher_course'),
            icon: Icons.person_search_outlined,
            title: '教师/开课查询',
            subtitle: '查全校任课教师与课程安排',
            badge: '选课助手',
            tint: scheme.primary,
            onTap: () => _openPage(context, const TeacherCourseQueryPage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_library'),
            icon: Icons.local_library_outlined,
            title: '图书馆与借阅',
            subtitle: '汇文 OPAC 查书与到期提醒',
            badge: '到期通知',
            tint: scheme.tertiary,
            onTap: () => _openPage(context, const LibraryPage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_campus_portal'),
            icon: Icons.travel_explore_outlined,
            title: '服务导航黄页',
            subtitle: 'WebVPN链接转换与双校区黄页',
            badge: '校外直连',
            tint: scheme.secondary,
            onTap: () => _openPage(context, const CampusPortalPage()),
          ),
        ];

        return Scaffold(
          backgroundColor: liquidGlass ? Colors.transparent : null,
          appBar: AppBar(
            flexibleSpace:
                liquidGlass ? const LiquidGlassAppBarBackground() : null,
            title: const Text('校园功能'),
            actions: [
              IconButton(
                tooltip: '功能引导',
                icon: const Icon(Icons.help_outline_rounded),
                onPressed: () => _openPage(
                  context,
                  const FeatureOnboardingPage(isReplay: true),
                ),
              ),
              const AppAboutActionButton(key: ValueKey('about_action_features')),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              LiquidGlassCard(
                enabled: liquidGlass,
                borderRadius: 20,
                tintColor: scheme.primaryContainer.withValues(
                  alpha: isDark ? 0.42 : 0.46,
                ),
                accentColor: scheme.primary,
                cardColor: scheme.primaryContainer,
                cardShape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: scheme.primary,
                        foregroundColor: scheme.onPrimary,
                        child: const Icon(Icons.explore_rounded, size: 22),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '校园工具箱',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: scheme.onPrimaryContainer,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '南理工常用校园工具一站直达',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: scheme.onPrimaryContainer
                                        .withValues(alpha: 0.82),
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  '常用服务',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              KeyedSubtree(
                key: controller.tourAnchors.featuresToolsGridKey,
                child: GridView.builder(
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
              ),
              const SizedBox(height: 16),
              LiquidGlassCard(
                enabled: liquidGlass,
                child: ListTile(
                  leading: Icon(Icons.lightbulb_outline, color: scheme.primary),
                  title: const Text('想要什么新功能？'),
                  subtitle: const Text('前往意见反馈告诉开发者'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openFeedback(context),
                ),
              ),
            ],
          ),
        );
      },
    );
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

class _FeatureToolSpec {
  const _FeatureToolSpec({
    required this.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.tint,
    required this.onTap,
  });

  final Key key;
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
                    const Spacer(),
                    Container(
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
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: tint,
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
