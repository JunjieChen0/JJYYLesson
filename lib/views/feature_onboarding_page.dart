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
      subtitle: '一次认证即可同步全学期教务数据，断网与校外也能安心查看',
      accentColor: Color(0xFF2563EB),
      icon: Icons.school_rounded,
      previewKind: _OnboardingPreviewKind.sync,
      highlights: [
        _OnboardingHighlight(
          icon: Icons.verified_user_outlined,
          title: '统一身份认证双端适配',
          detail: '支持本科教务 (bkjw) 与研究生系统登录，自动加密口令并一站式同步课表、成绩、四六级与考试。',
        ),
        _OnboardingHighlight(
          icon: Icons.vpn_lock_outlined,
          title: '内置校外 WebVPN 直连',
          detail: '无需安装额外 VPN 客户端，校外直接切换 WebVPN 模式即可查询空教室、校历与失物招领。',
        ),
        _OnboardingHighlight(
          icon: Icons.backup_outlined,
          title: '多格式本地安全备份',
          detail: '支持 JSON 全量备份导出/恢复，也可导出教务 .xls 课表或通用 .ics 日历文件导入系统日历。',
        ),
      ],
    ),
    _OnboardingModuleSpec(
      chipLabel: '多维课表',
      badge: '第二步 · 核心课表',
      title: '多维课表、调课与作业 DDL',
      subtitle: '日/周/学期视图随心切换，课程笔记与壁纸长图一应俱全',
      accentColor: Color(0xFF0EA5E9),
      icon: Icons.calendar_view_week_rounded,
      previewKind: _OnboardingPreviewKind.schedule,
      highlights: [
        _OnboardingHighlight(
          icon: Icons.touch_app_outlined,
          title: '三视图切换与快捷手势',
          detail: '单击顶栏胶囊在「日课表 / 周课表 / 学期课表」间轮转，长按直接点选模式；点击标题一键回今天，还支持全屏沉浸视图。',
        ),
        _OnboardingHighlight(
          icon: Icons.edit_calendar_outlined,
          title: '灵活调课与自定义添课',
          detail: '支持手动添课、同位课程切换，以及针对单周的「停课 / 调课 / 加课」，节假日补课调休轻松应对。',
        ),
        _OnboardingHighlight(
          icon: Icons.assignment_turned_in_outlined,
          title: '课程备忘、DDL 与高清导出',
          detail: '点击课程即可记录老师邮箱、一键复制群号、添加作业 DDL 待办徽章，还可生成分享长图与 9:20 锁屏壁纸。',
        ),
      ],
    ),
    _OnboardingModuleSpec(
      chipLabel: '成绩模拟',
      badge: '第三步 · 学业分析',
      title: '成绩分析与交互式绩点模拟',
      subtitle: '紧贴南理工 4.00 满绩换算口径，随时推演目标绩点',
      accentColor: Color(0xFF7C3AED),
      icon: Icons.analytics_rounded,
      previewKind: _OnboardingPreviewKind.gpa,
      highlights: [
        _OnboardingHighlight(
          icon: Icons.calculate_outlined,
          title: '南理工官方 4.00 绩点规则',
          detail: '内置十级制 (优90/良80) 与五级中位切换，智能处理「通过 / 合格 / 免修」学分而不拉低均分，并支持缓考标记。',
        ),
        _OnboardingHighlight(
          icon: Icons.tune_rounded,
          title: '交互式 GPA 实时推演',
          detail: '支持添加虚拟预计成绩或试改已有分数、一键对比模拟前后变化，轻松规划保研与奖学金目标均分。',
        ),
        _OnboardingHighlight(
          icon: Icons.manage_search_rounded,
          title: '学期折叠、筛选与四六级汇总',
          detail: '按学期分组统计学分与绩点，支持课程搜索、多维度排序、单科学分绩点拆解及四六级/等级考试独立看板。',
        ),
      ],
    ),
    _OnboardingModuleSpec(
      chipLabel: '桌面提醒',
      badge: '第四步 · 桌面触达',
      title: '桌面小组件与准点本地提醒',
      subtitle: '无需打开 App 也能掌握下节课时间，上课与考试提前准点通知',
      accentColor: Color(0xFF16A34A),
      icon: Icons.widgets_rounded,
      previewKind: _OnboardingPreviewKind.widgets,
      highlights: [
        _OnboardingHighlight(
          icon: Icons.view_quilt_outlined,
          title: '3 款原生桌面小组件',
          detail: '提供「今日课程列表 (4×2)」「下一节课迷你卡 (2×2)」「本周课表概览 (4×3，支持桌面切周)」，可跟随主题深浅色。',
        ),
        _OnboardingHighlight(
          icon: Icons.admin_panel_settings_outlined,
          title: '国产系统一键授权引导',
          detail: '针对小米澎湃OS/MIUI、vivo OriginOS、OPPO ColorOS 与鸿蒙提供「桌面快捷方式」权限快捷跳转与手动入口指引。',
        ),
        _OnboardingHighlight(
          icon: Icons.notifications_active_outlined,
          title: '课前与考前本地精确闹钟',
          detail: '支持课前 10–30 分钟提醒（可单科免打扰、自动跳过停课周），以及考前一天 20:00 预提醒与开考前考场座位提醒。',
        ),
      ],
    ),
    _OnboardingModuleSpec(
      chipLabel: '校园工具',
      badge: '第五步 · 实用服务',
      title: '南理工专属校园工具箱',
      subtitle: '矢量地图、空教室、好友约课、WebVPN黄页、校历与失物招领六大工具一站直达',
      accentColor: Color(0xFFD97706),
      icon: Icons.explore_rounded,
      previewKind: _OnboardingPreviewKind.campus,
      highlights: [
        _OnboardingHighlight(
          icon: Icons.map_outlined,
          title: '矢量 GIS 地图、校历与空教室',
          detail: '十倍无损缩放双校区矢量地图关联课表教室；同步教务周历，按大节筛查实时空教室。',
        ),
        _OnboardingHighlight(
          icon: Icons.groups_outlined,
          title: '好友课表共同空闲对比',
          detail: '一键生成 GZip 加密分享口令（可选隐藏课名隐私模式），多人热力矩阵秒查共同空闲自习时间。',
        ),
        _OnboardingHighlight(
          icon: Icons.travel_explore_outlined,
          title: '服务导航黄页与失物招领',
          detail: '支持校内网址与 WebVPN 双向转换、12 项常用系统直达、双校区紧急电话拨号及智慧理工失物招领。',
        ),
      ],
    ),
    _OnboardingModuleSpec(
      chipLabel: '个性外观',
      badge: '第六步 · 个性与更新',
      title: '液态玻璃外观与国内极速更新',
      subtitle: '打造专属于你的清爽课表界面，持续获取流畅稳定的版本更新',
      accentColor: Color(0xFFDB2777),
      icon: Icons.auto_awesome_rounded,
      previewKind: _OnboardingPreviewKind.appearance,
      highlights: [
        _OnboardingHighlight(
          icon: Icons.blur_on_rounded,
          title: '液态玻璃与 10 套课程配色',
          detail: '可开关通透液态玻璃效果、跟随系统深浅色，搭配 10 套精选课程调色盘、自定义背景壁纸与个人头像。',
        ),
        _OnboardingHighlight(
          icon: Icons.rocket_launch_outlined,
          title: 'CNB 国内直连极速更新',
          detail: '优先接入 CNB 国内高速源与多条 GitHub 镜像，自动匹配设备 CPU 架构并完成 SHA-256 完整性校验后一键安装。',
        ),
        _OnboardingHighlight(
          icon: Icons.replay_circle_filled_outlined,
          title: '随时在「设置 → 功能引导」重温',
          detail: '本次导览仅会在首次安装时展示；后续版本更新不会打扰你，也可随时在设置或功能页右上角再次查看。',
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
          '停/调/加课 + DDL',
          '9:20 锁屏壁纸',
        ],
      _OnboardingPreviewKind.gpa => const [
          '4.00 满绩换算',
          '虚拟成绩模拟',
          '四六级考级',
        ],
      _OnboardingPreviewKind.widgets => const [
          '4×2 今日课程',
          '2×2 下一节课',
          '4×3 本周网格',
        ],
      _OnboardingPreviewKind.campus => const [
          '实时空教室',
          '双校区地图',
          '校历 · 失物招领',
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
