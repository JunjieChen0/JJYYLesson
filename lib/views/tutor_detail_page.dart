import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../models/tutor.dart';
import '../services/tutor_service.dart';
import '../utils/html_blocks.dart';
import '../utils/open_external_link.dart';
import '../widgets/html_blocks_view.dart';
import '../widgets/school_site_widgets.dart';
import '../widgets/student_affairs_widgets.dart';
import 'teacher_course_query_page.dart';
import 'tutors_page.dart';

/// What the personal page of a teacher says, and the way to their courses.
class TutorDetailPage extends StatelessWidget {
  const TutorDetailPage({
    super.key,
    required this.service,
    required this.tutor,
  });

  final TutorService service;
  final Tutor tutor;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return XgScaffold(
      title: tutor.name,
      actions: [
        if (tutor.page case final page?)
          IconButton(
            tooltip: l10n.schoolSiteOpenSite,
            icon: const Icon(Icons.open_in_new_rounded),
            onPressed: () => openExternalLink(context, page),
          ),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: _buildHead(context),
          ),
          Expanded(
            child: XgLoader<TutorProfile>(
              isPublic: true,
              describeError: describeSiteError,
              load: () => service.loadProfile(tutor),
              builder: (context, profile) => SelectionArea(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    if (profile.fields.isNotEmpty)
                      XgCard(
                        child: Column(
                          children: [
                            for (final (:label, :value) in profile.fields)
                              XgField(label, value),
                          ],
                        ),
                      ),
                    for (final (:title, :html) in profile.sections)
                      XgCard(
                        title: title,
                        child: HtmlBlocksView(parseHtmlBlocks(html)),
                      ),
                    if (profile.isEmpty) SiteEmptyText(l10n.tutorNoProfile),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHead(BuildContext context) {
    final theme = Theme.of(context);
    return XgCard(
      child: Row(
        children: [
          TutorPhoto(tutor, size: 64),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (tutor.department.isNotEmpty)
                  Text(tutor.department, style: theme.textTheme.bodyMedium),
                if (tutor.subject.isNotEmpty)
                  Text(
                    tutor.subject,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: tutorTags(context, tutor),
                ),
                const SizedBox(height: 4),
                TextButton.icon(
                  key: const ValueKey('tutor_courses'),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          TeacherCourseQueryPage(teacherName: tutor.name),
                    ),
                  ),
                  icon: const Icon(Icons.calendar_view_week_rounded),
                  label: Text(context.l10n.tutorCourses),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
