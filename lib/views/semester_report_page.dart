import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../services/app_update_service.dart';
import '../services/gallery_saver_service.dart';
import '../services/semester_report_service.dart';
import '../widgets/peer_qr_sheet.dart';

/// Displays an aesthetic 9:16 semester summary card and exports a 3.0x PNG poster.
class SemesterReportPage extends StatefulWidget {
  const SemesterReportPage({super.key});

  @override
  State<SemesterReportPage> createState() => _SemesterReportPageState();
}

class _SemesterReportPageState extends State<SemesterReportPage> {
  final GlobalKey _posterKey = GlobalKey();
  bool _saving = false;
  int _paletteIndex = 0;

  static const List<List<Color>> _themes = [
    [Color(0xFF1E1B4B), Color(0xFF312E81), Color(0xFF4F46E5)],
    [Color(0xFF0F172A), Color(0xFF1E3A8A), Color(0xFF0284C7)],
    [Color(0xFF134E4A), Color(0xFF0F766E), Color(0xFF0D9488)],
    [Color(0xFF4C1D95), Color(0xFF7C3AED), Color(0xFFEC4899)],
  ];

  Future<void> _savePoster() async {
    setState(() => _saving = true);
    try {
      final png = await captureBoundaryPngBytes(_posterKey, pixelRatio: 3.0);
      if (png == null || png.isEmpty) return;
      final res = await GallerySaverService.saveImage(
        bytes: Uint8List.fromList(png),
        fileName: 'JJYY_SemesterReport_${DateTime.now().millisecondsSinceEpoch}.png',
        mimeType: 'image/png',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final scheduleVm = controller.scheduleViewModel;
    final scoresVm = controller.scoresViewModel;
    final settings = controller.settingsViewModel.settings;
    final report = SemesterReportService.generate(
      schedule: scheduleVm.schedule,
      baseCourses: scheduleVm.allBaseCourses,
      adjustments: scheduleVm.adjustments,
      totalWeeks: settings.totalWeeks,
      scores: scoresVm.baseScores,
      catalog: scheduleVm.catalog,
      levelStandard: scoresVm.levelStandard,
    );
    final gradient = _themes[_paletteIndex % _themes.length];

    return Scaffold(
      appBar: AppBar(
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('学期总结报告海报'),
        ),
        actions: [
          IconButton(
            tooltip: '切换渐变主题',
            icon: const Icon(Icons.palette_outlined),
            onPressed: () =>
                setState(() => _paletteIndex = (_paletteIndex + 1) % _themes.length),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: AspectRatio(
                aspectRatio: 9 / 16,
                child: RepaintBoundary(
                  key: _posterKey,
                  child: _PosterCanvas(
                    report: report,
                    colors: gradient,
                    studentId: controller.loginViewModel.lastStudentId,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _saving ? null : _savePoster,
            icon: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download_rounded),
            label: const Text('保存高清 9:16 分享长图'),
          ),
        ],
      ),
    );
  }
}

class _PosterCanvas extends StatelessWidget {
  const _PosterCanvas({
    required this.report,
    required this.colors,
    required this.studentId,
  });

  final SemesterReportSummary report;
  final List<Color> colors;
  final String studentId;

  @override
  Widget build(BuildContext context) {
    final topCats = report.categoryDistribution.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.last.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    report.semester,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'JJYY课表 · 学期足迹',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            '这一学期，\n你在课堂留下的时光',
            style: TextStyle(
              color: Colors.white,
              fontSize: 21,
              height: 1.22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.45,
            children: [
              _StatBox(
                title: '总上课次数',
                value: '${report.totalSessions} 次',
                sub: '${report.uniqueCourseCount} 门课程 · ${report.totalHours.toStringAsFixed(0)} 小时',
              ),
              _StatBox(
                title: '早八奔赴',
                value: '${report.earlyEightCount} 次',
                sub: '08:00 准点开课',
              ),
              _StatBox(
                title: '最晚下课',
                value: report.latestEndTimeText,
                sub: report.latestEndSection > 0
                    ? '第 ${report.latestEndSection} 节披星而归'
                    : '暂无晚课记录',
              ),
              _StatBox(
                title: '最忙的一天',
                value: report.busiestWeekdayLabel,
                sub: '全学期共 ${report.busiestWeekdaySessions} 节次',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '高频打卡教学楼',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  report.topBuildings.isEmpty
                      ? '本学期暂无教室统计'
                      : report.topBuildings
                          .map((e) => '${e.key} (${e.value}次)')
                          .join(' · '),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        '课程分布与学业成果',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (report.gpaSummary.gpaCredits > 0)
                      Text(
                        '${report.isSemesterGpa ? '本学期' : '累计'} GPA ${report.gpaSummary.gpa4Scale.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Colors.amberAccent,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final entry in topCats.take(5))
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${entry.key} ${entry.value}门',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: Text(
                  studentId.isNotEmpty
                      ? '南京理工大学 · $studentId'
                      : '南京理工大学 · NJUST',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),
              ),
              const Text(
                'JJYYLesson v${AppUpdateService.fallbackVersionName}',
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.title,
    required this.value,
    required this.sub,
  });

  final String title;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
