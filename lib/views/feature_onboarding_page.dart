import 'dart:async';

import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../widgets/liquid_glass.dart';

class FeatureOnboardingPage extends StatefulWidget {
  const FeatureOnboardingPage({
    super.key,
    this.isReplay = false,
    this.onFinish,
  });

  final bool isReplay;
  final FutureOr<void> Function()? onFinish;

  @override
  State<FeatureOnboardingPage> createState() => _FeatureOnboardingPageState();
}

class _FeatureOnboardingPageState extends State<FeatureOnboardingPage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _markedPresented = false;
  bool _finishing = false;

  static const List<_OnboardingModuleSpec> _modules = [
    _OnboardingModuleSpec(
      chipLabel: '同步登录',
      badge: '第一步 · 一键同步',
      title: '教务同步与校外直连',
      subtitle: '登录一次就能同步整学期的教务数据，断网或在校外也能查看',
      accentColor: Color(0xFF2563EB),
      icon: Icons.school_rounded,
      previewKind: _OnboardingPreviewKind.sync,
      highlights: [
        _OnboardingHighlight(
          icon: Icons.verified_user_outlined,
          title: '本科与研究生系统都能用',
          detail: '用统一身份认证登录本科教务或研究生系统，自动同步课表、成绩、四六级和考试安排，口令加密保存。',
        ),
        _OnboardingHighlight(
          icon: Icons.vpn_lock_outlined,
          title: '校外直接走 WebVPN',
          detail: '不用另装 VPN 客户端，在校外切到 WebVPN 模式就能查空教室、校历和失物招领。',
        ),
        _OnboardingHighlight(
          icon: Icons.backup_outlined,
          title: '本地备份与导出',
          detail: '可导出 / 恢复 JSON 全量备份，也能导出教务 .xls 课表，或导出 .ics 文件导入系统日历。',
        ),
      ],
    ),
    _OnboardingModuleSpec(
      chipLabel: '多维课表',
      badge: '第二步 · 核心课表',
      title: '课表、万年历与调课',
      subtitle: '日 / 周 / 学期三种视图，配合万年历和滑动切页，查课更顺手',
      accentColor: Color(0xFF0EA5E9),
      icon: Icons.calendar_view_week_rounded,
      previewKind: _OnboardingPreviewKind.schedule,
      highlights: [
        _OnboardingHighlight(
          icon: Icons.touch_app_outlined,
          title: '三种视图与滑动切页',
          detail: '点顶栏按钮在日 / 周 / 学期课表间轮换，长按直接选择，点标题回到今天。成绩、考试等页面左右滑动即可切页；课表页的横滑用来翻周，需先长按再左右拖动才切页，底栏也可以滑动选择。',
        ),
        _OnboardingHighlight(
          icon: Icons.calendar_month_outlined,
          title: '万年历：农历、节气与假期',
          detail: '课表页的日历按钮和「功能 → 校历」都是万年历，可翻到 1901–2099 任意月份，显示农历、二十四节气、传统节日、法定放假与调休，有考试的日子会标出来；点学期内任意一天即可查看当天课表。',
        ),
        _OnboardingHighlight(
          icon: Icons.edit_calendar_outlined,
          title: '自定义添课与单周调课',
          detail: '可手动添课、切换同一时段的课程，也能针对某一周停课、调课或加课，节假日补课也好处理。',
        ),
        _OnboardingHighlight(
          icon: Icons.assignment_turned_in_outlined,
          title: '课程备忘、作业 DDL 与导出',
          detail: '点开课程可记下老师邮箱、复制群号、添加作业截止提醒；还能把课表导出成分享长图或 9:20 锁屏壁纸。',
        ),
      ],
    ),
    _OnboardingModuleSpec(
      chipLabel: '成绩模拟',
      badge: '第三步 · 学业分析',
      title: '成绩分析与交互式绩点模拟',
      subtitle: '按南理工 4.00 满绩口径计算，随时推算目标绩点',
      accentColor: Color(0xFF7C3AED),
      icon: Icons.analytics_rounded,
      previewKind: _OnboardingPreviewKind.gpa,
      highlights: [
        _OnboardingHighlight(
          icon: Icons.calculate_outlined,
          title: '南理工 4.00 绩点规则',
          detail: '支持十级制（优 90 / 良 80）与五级制换算，「通过 / 合格 / 免修」不计入均分，也支持缓考标记。',
        ),
        _OnboardingHighlight(
          icon: Icons.tune_rounded,
          title: '绩点模拟',
          detail: '试改已有分数或加入预计成绩，实时对比模拟前后的绩点，方便规划保研和奖学金目标。',
        ),
        _OnboardingHighlight(
          icon: Icons.manage_search_rounded,
          title: '按学期统计与四六级',
          detail: '按学期汇总学分和绩点，可搜索、排序课程，查看单科明细；四六级与等级考试单独展示。',
        ),
      ],
    ),
    _OnboardingModuleSpec(
      chipLabel: '桌面提醒',
      badge: '第四步 · 桌面触达',
      title: '桌面小组件与准点本地提醒',
      subtitle: '不打开 App 也能看到下节课，上课和考试前准时提醒',
      accentColor: Color(0xFF16A34A),
      icon: Icons.widgets_rounded,
      previewKind: _OnboardingPreviewKind.widgets,
      highlights: [
        _OnboardingHighlight(
          icon: Icons.view_quilt_outlined,
          title: '3 款原生桌面小组件',
          detail: '今日课程与考试（4×2）、课程与考试迷你卡（2×2）、本周课表（4×3，可在桌面切周），跟随深浅色主题。',
        ),
        _OnboardingHighlight(
          icon: Icons.admin_panel_settings_outlined,
          title: '国产系统授权指引',
          detail: '针对小米澎湃 OS / MIUI、vivo OriginOS、OPPO ColorOS 和鸿蒙，提供「桌面快捷方式」权限的跳转入口与手动设置说明。',
        ),
        _OnboardingHighlight(
          icon: Icons.notifications_active_outlined,
          title: '课前与考前提醒',
          detail: '课前 10–30 分钟提醒（可按课程关闭，停课周自动跳过）；考前一天 20:00 预提醒，开考前再提醒考场座位。',
        ),
      ],
    ),
    _OnboardingModuleSpec(
      chipLabel: '校园工具',
      badge: '第五步 · 实用服务',
      title: '南理工专属校园工具箱',
      subtitle: '地图、空教室、好友约课、服务导航、万年历校历和失物招领，一页直达',
      accentColor: Color(0xFFD97706),
      icon: Icons.explore_rounded,
      previewKind: _OnboardingPreviewKind.campus,
      highlights: [
        _OnboardingHighlight(
          icon: Icons.map_outlined,
          title: '校区地图、万年历校历与空教室',
          detail: '双校区矢量地图可无损缩放并定位上课教室；校历是带农历、节气和假期的万年历；空教室可按大节筛选。',
        ),
        _OnboardingHighlight(
          icon: Icons.groups_outlined,
          title: '好友共同空闲',
          detail: '生成分享口令（可隐藏课程名），导入多位好友后用热力图找出大家都有空的时间。',
        ),
        _OnboardingHighlight(
          icon: Icons.travel_explore_outlined,
          title: '服务导航与失物招领',
          detail: '校内网址与 WebVPN 地址互转，12 个常用系统直达，双校区紧急电话一键拨打，接入智慧理工失物招领。',
        ),
      ],
    ),
    _OnboardingModuleSpec(
      chipLabel: '个性外观',
      badge: '第六步 · 个性与更新',
      title: '液态玻璃外观与快速更新',
      subtitle: '按自己的喜好调整界面，新版本从国内源快速下载',
      accentColor: Color(0xFFDB2777),
      icon: Icons.auto_awesome_rounded,
      previewKind: _OnboardingPreviewKind.appearance,
      highlights: [
        _OnboardingHighlight(
          icon: Icons.blur_on_rounded,
          title: '液态玻璃与 10 套课程配色',
          detail: '可开关液态玻璃效果、跟随系统深浅色，有 10 套课程配色，还能自定义背景壁纸和头像。',
        ),
        _OnboardingHighlight(
          icon: Icons.rocket_launch_outlined,
          title: 'CNB 国内源更新',
          detail: '优先从 CNB 国内源下载，并有多条 GitHub 镜像备用；自动选择匹配 CPU 架构的安装包，校验 SHA-256 后安装。',
        ),
        _OnboardingHighlight(
          icon: Icons.replay_circle_filled_outlined,
          title: '随时在「设置」里重温',
          detail: '本导览只在首次安装时出现。之后可在「设置 → 图文功能导览」重看，或用「实操交互引导」跟着高亮一步步操作。',
        ),
      ],
    ),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_markedPresented && !widget.isReplay) {
      _markedPresented = true;
      unawaited(AppScope.of(context).onboardingService.markTourCompleted());
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    if (_finishing) return;
    _finishing = true;
    try {
      if (widget.onFinish != null) {
        await widget.onFinish!.call();
      } else if (mounted) {
        Navigator.of(context).maybePop();
      }
    } finally {
      _finishing = false;
    }
  }

  Future<void> _goToPage(int index) async {
    final target = index.clamp(0, _modules.length - 1);
    await _pageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final settingsVm = controller.settingsViewModel;

    return ListenableBuilder(
      listenable: settingsVm,
      builder: (context, _) {
        final liquidGlass = settingsVm.settings.liquidGlass;
        final scheme = Theme.of(context).colorScheme;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final currentModule = _modules[_currentPage];

        return Stack(
          fit: StackFit.expand,
          children: [
            if (liquidGlass) const LiquidGlassBackdrop(),
            Scaffold(
              backgroundColor: liquidGlass
                  ? Colors.transparent
                  : scheme.surface,
              body: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 12, 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: currentModule.accentColor.withValues(
                                    alpha: isDark ? 0.24 : 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.auto_awesome_rounded,
                                      size: 15,
                                      color: currentModule.accentColor,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        '全功能导览 · ${_currentPage + 1}/${_modules.length}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: currentModule.accentColor,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            key: const ValueKey('onboarding_skip_btn'),
                            onPressed: _completeOnboarding,
                            child: Text(widget.isReplay ? '关闭' : '跳过'),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: 44,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        scrollDirection: Axis.horizontal,
                        itemCount: _modules.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 6),
                        itemBuilder: (context, idx) {
                          final mod = _modules[idx];
                          final selected = idx == _currentPage;
                          return ChoiceChip(
                            label: Text(mod.chipLabel),
                            selected: selected,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) => _goToPage(idx),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: _modules.length,
                        onPageChanged: (idx) {
                          setState(() => _currentPage = idx);
                        },
                        itemBuilder: (context, idx) {
                          final mod = _modules[idx];
                          return _OnboardingSlide(
                            module: mod,
                            liquidGlass: liquidGlass,
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: Row(
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var i = 0; i < _modules.length; i++)
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  margin: const EdgeInsets.only(right: 5),
                                  height: 7,
                                  width: i == _currentPage ? 20 : 7,
                                  decoration: BoxDecoration(
                                    color: i == _currentPage
                                        ? currentModule.accentColor
                                        : scheme.outlineVariant,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                            ],
                          ),
                          const Spacer(),
                          if (_currentPage > 0) ...[
                            OutlinedButton(
                              key: const ValueKey('onboarding_prev_btn'),
                              onPressed: () => _goToPage(_currentPage - 1),
                              child: const Text('上一页'),
                            ),
                            const SizedBox(width: 8),
                          ],
                          FilledButton.icon(
                            key: const ValueKey('onboarding_next_btn'),
                            onPressed: _currentPage == _modules.length - 1
                                ? _completeOnboarding
                                : () => _goToPage(_currentPage + 1),
                            icon: Icon(
                              _currentPage == _modules.length - 1
                                  ? Icons.check_rounded
                                  : Icons.arrow_forward_rounded,
                              size: 18,
                            ),
                            label: Text(
                              _currentPage == _modules.length - 1
                                  ? (widget.isReplay ? '完成查看' : '开始使用')
                                  : '下一步',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

enum _OnboardingPreviewKind {
  sync,
  schedule,
  gpa,
  widgets,
  campus,
  appearance,
}

class _OnboardingHighlight {
  const _OnboardingHighlight({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;
}

class _OnboardingModuleSpec {
  const _OnboardingModuleSpec({
    required this.chipLabel,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.icon,
    required this.previewKind,
    required this.highlights,
  });

  final String chipLabel;
  final String badge;
  final String title;
  final String subtitle;
  final Color accentColor;
  final IconData icon;
  final _OnboardingPreviewKind previewKind;
  final List<_OnboardingHighlight> highlights;
}

class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({
    required this.module,
    required this.liquidGlass,
  });

  final _OnboardingModuleSpec module;
  final bool liquidGlass;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LiquidGlassCard(
            enabled: liquidGlass,
            borderRadius: 22,
            tintColor: module.accentColor.withValues(
              alpha: isDark ? 0.24 : 0.14,
            ),
            accentColor: module.accentColor,
            cardColor: module.accentColor.withValues(
              alpha: isDark ? 0.16 : 0.08,
            ),
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: module.accentColor,
                        foregroundColor: Colors.white,
                        child: Icon(module.icon, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              module.badge,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: module.accentColor,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              module.title,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    module.subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                  ),
                  const SizedBox(height: 12),
                  _buildPreviewStrip(context, module),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (final item in module.highlights)
            LiquidGlassCard(
              enabled: liquidGlass,
              borderRadius: 16,
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: module.accentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        item.icon,
                        size: 20,
                        color: module.accentColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.detail,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  height: 1.45,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPreviewStrip(
    BuildContext context,
    _OnboardingModuleSpec mod,
  ) {
    final labels = switch (mod.previewKind) {
      _OnboardingPreviewKind.sync => const [
          '统一身份认证',
          'WebVPN 校外直连',
          'JSON / .xls / .ics',
        ],
      _OnboardingPreviewKind.schedule => const [
          '日 / 周 / 学期三视图',
          '万年历 · 节气假期',
          '左右滑动切页',
        ],
      _OnboardingPreviewKind.gpa => const [
          '4.00 满绩换算',
          '虚拟成绩模拟',
          '四六级考级',
        ],
      _OnboardingPreviewKind.widgets => const [
          '4×2 今日课程与考试',
          '2×2 课程与考试迷你卡',
          '4×3 本周网格',
        ],
      _OnboardingPreviewKind.campus => const [
          '实时空教室',
          '双校区地图',
          '万年历校历 · 失物招领',
        ],
      _OnboardingPreviewKind.appearance => const [
          '液态玻璃材质',
          '10 套主题配色',
          'CNB 极速更新',
        ],
    };
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final label in labels)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface.withValues(
                    alpha: 0.78,
                  ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: mod.accentColor.withValues(alpha: 0.28),
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: mod.accentColor,
              ),
            ),
          ),
      ],
    );
  }
}
