import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../models/site_option.dart';
import '../models/tutor.dart';
import '../services/pan_download_service.dart';
import '../services/tutor_service.dart';
import '../utils/open_external_link.dart';
import '../widgets/school_site_widgets.dart';
import '../widgets/student_affairs_widgets.dart';
import 'tutor_detail_page.dart';
import 'tutor_stats_page.dart';

/// Everybody who supervises graduates, whatever the college.
class TutorsPage extends StatefulWidget {
  const TutorsPage({super.key, this.createService = TutorService.new});

  /// Replaced in tests.
  final TutorService Function() createService;

  /// Opens this page, or the site where the app cannot read it.
  static Future<void> open(BuildContext context) =>
      PanDownloadService.isSupported
          ? Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const TutorsPage()),
            )
          : openExternalLink(context, Tutor.site);

  @override
  State<TutorsPage> createState() => _TutorsPageState();
}

class _TutorsPageState extends State<TutorsPage> {
  static const _careers = [
    '教授',
    '副教授',
    '研究员',
    '副研究员',
    '讲师',
    '高级工程师',
  ];

  late final TutorService _service = widget.createService();
  final _search = TextEditingController();
  TutorFilter _filter =
      (kind: TutorKind.tutors, collegeId: '', career: '', search: '');
  List<SiteOption> _colleges = const [];

  @override
  void dispose() {
    _search.dispose();
    _service.close();
    super.dispose();
  }

  void _apply(TutorFilter filter) {
    if (filter == _filter) return;
    setState(() => _filter = filter);
  }

  void _submitSearch(String text) => _apply((
        kind: _filter.kind,
        collegeId: _filter.collegeId,
        career: _filter.career,
        search: text.trim(),
      ));

  Future<TutorList> _load() async {
    final colleges = await _service.loadColleges();
    if (mounted && !identical(colleges, _colleges)) {
      setState(() => _colleges = colleges);
    }
    return _service.load(_filter);
  }

  Future<void> _openStats() async {
    final collegeId = await Navigator.push(
      context,
      MaterialPageRoute<String>(
        builder: (_) => TutorStatsPage(service: _service),
      ),
    );
    if (!mounted || collegeId == null) return;
    _search.clear();
    _apply((
      kind: TutorKind.tutors,
      collegeId: collegeId,
      career: '',
      search: '',
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return XgScaffold(
      title: l10n.featureTutorsTitle,
      actions: [
        IconButton(
          key: const ValueKey('tutor_stats'),
          tooltip: l10n.tutorStats,
          icon: const Icon(Icons.bar_chart_rounded),
          onPressed: _openStats,
        ),
        IconButton(
          tooltip: l10n.schoolSiteOpenSite,
          icon: const Icon(Icons.open_in_new_rounded),
          onPressed: () => openExternalLink(context, Tutor.site),
        ),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              key: const ValueKey('tutor_search'),
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: _submitSearch,
              decoration: InputDecoration(
                isDense: true,
                hintText: l10n.tutorSearchHint,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _filter.search.isEmpty
                    ? null
                    : IconButton(
                        tooltip: MaterialLocalizations.of(context)
                            .clearButtonTooltip,
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _search.clear();
                          _submitSearch('');
                        },
                      ),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          _buildFilters(l10n),
          Expanded(
            child: XgLoader<TutorList>(
              key: ValueKey(_filter),
              isPublic: true,
              describeError: describeSiteError,
              load: _load,
              builder: (context, list) => SitePagedList<Tutor>(
                first: list.page,
                isPublic: true,
                emptyText: l10n.tutorNone,
                header: list.total == 0
                    ? null
                    : Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          l10n.tutorTotal(list.total),
                          textAlign: TextAlign.end,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                itemBuilder: (context, tutor) => _TutorCard(
                  tutor: tutor,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          TutorDetailPage(service: _service, tutor: tutor),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters(AppLocalizations l10n) {
    final (:kind, :collegeId, :career, :search) = _filter;
    final kinds = [
      SiteOption(TutorKind.tutors.name, l10n.tutorKindAll),
      SiteOption(TutorKind.doctoral.name, l10n.tutorKindDoctoral),
      SiteOption(TutorKind.everyone.name, l10n.tutorKindEveryone),
    ];
    String labelOf(List<SiteOption> options, String value, String otherwise) =>
        options.where((option) => option.value == value).firstOrNull?.label ??
        otherwise;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        child: Row(
          spacing: 8,
          children: [
            SiteOptionButton(
              title: l10n.tutorKind,
              label: labelOf(kinds, kind.name, l10n.tutorKind),
              options: kinds,
              selected: kind.name,
              isActive: kind != TutorKind.tutors,
              onSelected: (value) => _apply((
                kind: TutorKind.values.byName(value),
                collegeId: collegeId,
                career: career,
                search: search,
              )),
            ),
            SiteOptionButton(
              title: l10n.tutorCollege,
              label: labelOf(_colleges, collegeId, l10n.tutorCollege),
              options: [SiteOption('', l10n.tutorAnyOption), ..._colleges],
              selected: collegeId,
              isActive: collegeId.isNotEmpty,
              onSelected: (value) => _apply((
                kind: kind,
                collegeId: value,
                career: career,
                search: search,
              )),
            ),
            SiteOptionButton(
              title: l10n.tutorCareer,
              label: career.isEmpty ? l10n.tutorCareer : career,
              options: [
                SiteOption('', l10n.tutorAnyOption),
                for (final name in _careers) SiteOption(name, name),
              ],
              selected: career,
              isActive: career.isNotEmpty,
              onSelected: (value) => _apply((
                kind: kind,
                collegeId: collegeId,
                career: value,
                search: search,
              )),
            ),
          ],
        ),
      ),
    );
  }
}

/// The picture of a teacher, or the first character of the name.
class TutorPhoto extends StatelessWidget {
  const TutorPhoto(this.tutor, {super.key, this.size = 48});

  final Tutor tutor;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initial = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      color: scheme.secondaryContainer,
      child: Text(
        tutor.name.characters.first,
        style: TextStyle(
          fontSize: size * 0.4,
          color: scheme.onSecondaryContainer,
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(size / 4),
      child: switch (tutor.photo) {
        null => initial,
        final photo => Image.network(
            '$photo',
            width: size,
            height: size,
            cacheWidth:
                (size * MediaQuery.devicePixelRatioOf(context)).round(),
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            errorBuilder: (_, _, _) => initial,
          ),
      },
    );
  }
}

/// The kinds of graduates somebody supervises, as tags.
List<Widget> tutorTags(BuildContext context, Tutor tutor) {
  final l10n = context.l10n;
  final scheme = Theme.of(context).colorScheme;
  return [
    if (tutor.career.isNotEmpty) XgTag(tutor.career),
    if (tutor.guidesDoctors) XgTag(l10n.tutorDoctoral, color: scheme.error),
    if (tutor.guidesMasters) XgTag(l10n.tutorMaster, color: scheme.tertiary),
  ];
}

class _TutorCard extends StatelessWidget {
  const _TutorCard({required this.tutor, required this.onTap});

  final Tutor tutor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return XgCard(
      onTap: onTap,
      child: Row(
        children: [
          TutorPhoto(tutor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tutor.name,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                if (tutor.department.isNotEmpty)
                  Text(tutor.department, style: muted),
                if (tutor.subject.isNotEmpty)
                  Text(
                    tutor.subject,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: muted,
                  ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: tutorTags(context, tutor),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}
