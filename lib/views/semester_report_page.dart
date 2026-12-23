import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../services/app_update_service.dart';
import '../services/gallery_saver_service.dart';
import '../services/semester_report_service.dart';
import '../widgets/peer_qr_sheet.dart';
import '../l10n/l10n.dart';
import '../widgets/donate_action_button.dart';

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
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(context.l10n.semReport0),
        ),
        actions: [
          IconButton(
            tooltip: context.l10n.semReport1,
            icon: const Icon(Icons.palette_outlined),
            onPressed: () =>
                setState(() => _paletteIndex = (_paletteIndex + 1) % _themes.length),
          ),
          const DonateActionButton(),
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
                // Lay the poster out at one fixed design size and scale it to
                // fit, so narrow phones and longer English copy keep the same
                // composition (and the exported image the same size).
                child: FittedBox(
                  child: SizedBox(
                    width: 360,
                    height: 640,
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
            label: Text(context.l10n.semReport2),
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
          // Longer copy (e.g. English) can exceed the fixed 9:16 canvas;
          // scale the body down to fit instead of overflowing the poster.
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: box.maxWidth,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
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
                      Flexible(
                        child: Text(
                          context.l10n.semReport3,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    context.l10n.semReport4,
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
                        title: context.l10n.semReport5,
                        value: context.l10n.semReport6(report.totalSessions),
                        sub: context.l10n.semReport7(report.uniqueCourseCount, report.totalHours.toStringAsFixed(0)),
                      ),
                      _StatBox(
                        title: context.l10n.semReport8,
                        value: context.l10n.semReport9(report.earlyEightCount),
                        sub: context.l10n.semReport10,
                      ),
                      _StatBox(
                        title: context.l10n.semReport11,
                        value: report.latestEndTimeText,
                        sub: report.latestEndSection > 0
                            ? context.l10n.semReport12(report.latestEndSection)
                            : context.l10n.semReport13,
                      ),
                      _StatBox(
                        title: context.l10n.semReport14,
                        value: report.busiestWeekdayLabel,
                        sub: context.l10n.semReport15(report.busiestWeekdaySessions),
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
                        Text(
                          context.l10n.semReport16,
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          report.topBuildings.isEmpty
                              ? context.l10n.semReport17
                              : report.topBuildings
                                  .map((e) => context.l10n.semReport18(e.key, e.value))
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
                            Expanded(
                              child: Text(
                                context.l10n.semReport19,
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
                                report.isSemesterGpa
                                    ? context.l10n.semReportGpaSemester(report.gpaSummary.gpa4Scale.toStringAsFixed(2))
                                    : context.l10n.semReportGpaCumulative(report.gpaSummary.gpa4Scale.toStringAsFixed(2)),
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
                                  context.l10n.semReport21(
                                    context.l10n.courseCategory(entry.key),
                                    entry.value,
                                  ),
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
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  studentId.isNotEmpty
                      ? context.l10n.semReport22(studentId)
                      : context.l10n.semReport23,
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
