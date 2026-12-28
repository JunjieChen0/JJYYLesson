import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../models/tutor.dart';
import '../services/tutor_service.dart';
import '../widgets/school_site_widgets.dart';
import '../widgets/stat_widgets.dart';
import '../widgets/student_affairs_widgets.dart';

/// How many supervisors each college has. Pops with the id of a college the
/// user wants to see.
class TutorStatsPage extends StatefulWidget {
  const TutorStatsPage({super.key, required this.service});

  final TutorService service;

  @override
  State<TutorStatsPage> createState() => _TutorStatsPageState();
}

class _TutorStatsPageState extends State<TutorStatsPage> {
  bool _hasLoaded = false;

  Future<TutorStats> _load() => widget.service.loadStats(renew: _hasLoaded);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return XgScaffold(
      title: l10n.tutorStats,
      body: XgLoader<TutorStats>(
        isPublic: true,
        describeError: describeSiteError,
        load: _load,
        onLoaded: (_) => _hasLoaded = true,
        builder: (context, stats) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          physics: const AlwaysScrollableScrollPhysics(),
          children: _buildStats(l10n, stats),
        ),
      ),
    );
  }

  List<Widget> _buildStats(AppLocalizations l10n, TutorStats stats) {
    final muted = Theme.of(context).textTheme.bodySmall;
    return [
      XgCard(
        child: StatNumbers([
          (label: l10n.tutorKindAll, value: '${stats.total}'),
          (label: l10n.tutorKindDoctoral, value: '${stats.doctoral}'),
          (label: l10n.tutorCollege, value: '${stats.colleges.length}'),
        ]),
      ),
      XgCard(
        title: l10n.tutorByCollege,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.tutorByCollegeHint, style: muted),
            const SizedBox(height: 4),
            for (final college in stats.colleges)
              StatBar(
                label: college.name.isEmpty ? l10n.tutorOther : college.name,
                note: l10n.tutorCounts(college.total, college.doctoral),
                share: college.total / stats.colleges.first.total,
                onTap: college.id.isEmpty
                    ? null
                    : () => Navigator.pop(context, college.id),
              ),
          ],
        ),
      ),
      XgCard(
        title: l10n.tutorByCareer,
        child: Column(
          children: [
            for (final career in stats.careers)
              StatBar(
                label: career.name.isEmpty ? l10n.tutorOther : career.name,
                note: '${career.total}',
                share: career.total / stats.careers.first.total,
              ),
          ],
        ),
      ),
      Text(l10n.tutorStatsSource, style: muted),
    ];
  }
}
