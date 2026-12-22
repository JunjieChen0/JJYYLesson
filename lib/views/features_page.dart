import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../services/app_update_service.dart';
import '../services/campus_balance_service.dart';
import '../widgets/app_about_dialog.dart';
import '../widgets/campus_balance_card.dart';
import '../widgets/feedback_dialog.dart';
import '../widgets/liquid_glass.dart';
import 'campus_map_page.dart';
import 'campus_portal_page.dart';
import 'empty_classroom_page.dart';
import 'feature_onboarding_page.dart';
import 'library_page.dart';
import 'login_page.dart';
import 'lost_found_page.dart';
import 'peer_schedule_page.dart';
import 'school_calendar_page.dart';
import 'teacher_course_query_page.dart';
import 'teaching_evaluation_page.dart';

/// 每个登录会话复用一个余额服务，保留已建立的 ehall2 会话与 cardWid。
final _balanceServices = Expando<CampusBalanceService>();
final _balanceServiceEpochs = Expando<int>();

class FeaturesPage extends StatelessWidget {
  const FeaturesPage({super.key});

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
            icon: Icons.map_outlined,
            title: context.l10n.featureMapTitle,
            subtitle: context.l10n.featureMapSubtitle,
            badge: context.l10n.featureMapBadge,
            tint: scheme.primary,
            onTap: () => _openPage(context, const CampusMapPage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_calendar'),
            icon: Icons.calendar_month_outlined,
            title: context.l10n.featureCalendarTitle,
            subtitle: context.l10n.featureCalendarSubtitle,
            badge: context.l10n.featureCalendarBadge,
            tint: scheme.tertiary,
            onTap: () => _openPage(context, const SchoolCalendarPage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_classroom'),
            icon: Icons.meeting_room_outlined,
            title: context.l10n.featureClassroomTitle,
            subtitle: context.l10n.featureClassroomSubtitle,
            badge: context.l10n.featureClassroomBadge,
            tint: scheme.secondary,
            onTap: () => _openPage(context, const EmptyClassroomPage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_lost_found'),
            icon: Icons.find_in_page_outlined,
            title: context.l10n.featureLostFoundTitle,
            subtitle: context.l10n.featureLostFoundSubtitle,
            badge: context.l10n.featureLostFoundBadge,
            tint: scheme.primary,
            onTap: () => _openPage(context, const LostFoundPage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_peer_schedule'),
            icon: Icons.groups_outlined,
            title: context.l10n.featurePeerTitle,
            subtitle: context.l10n.featurePeerSubtitle,
            badge: context.l10n.featurePeerBadge,
            tint: scheme.tertiary,
            onTap: () => _openPage(context, const PeerSchedulePage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_teacher_course'),
            icon: Icons.person_search_outlined,
            title: context.l10n.featureTeacherTitle,
            subtitle: context.l10n.featureTeacherSubtitle,
            badge: context.l10n.featureTeacherBadge,
            tint: scheme.primary,
            onTap: () => _openPage(context, const TeacherCourseQueryPage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_evaluation'),
            icon: Icons.rate_review_outlined,
            title: context.l10n.featureEvalTitle,
            subtitle: context.l10n.featureEvalSubtitle,
            badge: context.l10n.featureEvalBadge,
            tint: scheme.secondary,
            onTap: () => _openPage(context, const TeachingEvaluationPage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_library'),
            icon: Icons.local_library_outlined,
            title: context.l10n.featureLibraryTitle,
            subtitle: context.l10n.featureLibrarySubtitle,
            badge: context.l10n.featureLibraryBadge,
            tint: scheme.tertiary,
            onTap: () => _openPage(context, const LibraryPage()),
          ),
          _FeatureToolSpec(
            key: const ValueKey('feature_card_campus_portal'),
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
              const AppAboutActionButton(key: ValueKey('about_action_features')),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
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
                  title: Text(context.l10n.featuresWantNew),
                  subtitle: Text(context.l10n.featuresWantNewSubtitle),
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
