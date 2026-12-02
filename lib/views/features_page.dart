import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../services/app_update_service.dart';
import '../widgets/feedback_dialog.dart';
import '../widgets/liquid_glass.dart';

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
        return Scaffold(
          backgroundColor: liquidGlass ? Colors.transparent : null,
          appBar: AppBar(
            flexibleSpace:
                liquidGlass ? const LiquidGlassAppBarBackground() : null,
            title: const Text('校园功能'),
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
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: scheme.primary,
                        foregroundColor: scheme.onPrimary,
                        child: const Icon(Icons.explore_rounded, size: 24),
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
                            const SizedBox(height: 3),
                            Text(
                              '南理工常用校园工具聚合，更多功能陆续上线中',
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
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  '常用服务',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _FeatureToolCard(
                      icon: Icons.map_outlined,
                      title: '校园地图',
                      subtitle: '校园建筑、教学楼与场馆导览',
                      tint: scheme.primary,
                      liquidGlass: liquidGlass,
                      onTap: () => _showComingSoon(context, '校园地图'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _FeatureToolCard(
                      icon: Icons.calendar_month_outlined,
                      title: '校历查询',
                      subtitle: '学期周次、节假日与重要节点',
                      tint: scheme.tertiary,
                      liquidGlass: liquidGlass,
                      onTap: () => _showComingSoon(context, '校历查询'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _FeatureToolCard(
                      icon: Icons.meeting_room_outlined,
                      title: '空教室查询',
                      subtitle: '按节次查找当前空闲自习教室',
                      tint: scheme.secondary,
                      liquidGlass: liquidGlass,
                      onTap: () => _showComingSoon(context, '空教室查询'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _FeatureToolCard(
                      icon: Icons.directions_bus_outlined,
                      title: '作息与班车',
                      subtitle: '上课作息时间与校车班次查询',
                      tint: scheme.primary,
                      liquidGlass: liquidGlass,
                      onTap: () => _showComingSoon(context, '作息与班车'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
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

  void _showComingSoon(BuildContext context, String title) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text('「$title」正在开发中，敬请期待')),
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

class _FeatureToolCard extends StatelessWidget {
  const _FeatureToolCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tint,
    required this.liquidGlass,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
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
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: tint.withValues(alpha: 0.14),
                    foregroundColor: tint,
                    child: Icon(icon, size: 20),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest.withValues(
                        alpha: 0.72,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '开发中',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
