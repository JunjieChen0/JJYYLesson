import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/consulting.dart';
import '../models/site_option.dart';
import '../services/consulting_service.dart';
import '../services/njust_ehall_service.dart';
import '../services/njust_session.dart';
import '../utils/html_text.dart';
import '../utils/open_external_link.dart';
import '../widgets/school_site_widgets.dart';
import '../widgets/student_affairs_widgets.dart';
import 'consulting_ask_page.dart';
import 'consulting_detail_page.dart';

/// Questions to the offices of the school, with their answers.
class ConsultingPage extends StatelessWidget {
  const ConsultingPage({super.key, this.createService = _createService});

  /// Replaced in tests.
  final ConsultingService Function(NjustSession session) createService;

  static ConsultingService _createService(NjustSession session) =>
      ConsultingService(NjustEhallService(session));

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return ListenableBuilder(
      listenable: controller.loginViewModel,
      // Another account must not see what was loaded before.
      builder: (context, _) => _ConsultingView(
        key: ValueKey(controller.loginViewModel.sessionEpoch),
        createService: () => createService(controller.session),
      ),
    );
  }
}

class _ConsultingView extends StatefulWidget {
  const _ConsultingView({super.key, required this.createService});

  final ConsultingService Function() createService;

  @override
  State<_ConsultingView> createState() => _ConsultingViewState();
}

class _ConsultingViewState extends State<_ConsultingView> {
  static const _everything = (
    zone: consultingAll,
    type: consultingAll,
    state: consultingAll,
    search: '',
  );

  late final ConsultingService _service = widget.createService();
  final _search = TextEditingController();
  final _mine = GlobalKey<XgLoaderState<ConsultingList>>();

  /// Counts up when what was browsed is out of date.
  int _version = 0;

  ConsultingFilter _filter = _everything;
  List<SiteOption> _zones = const [];
  bool _showsMine = false;

  /// Loaded when first shown, and kept from then on.
  bool _hasShownMine = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _apply(ConsultingFilter filter) {
    if (filter == _filter) return;
    setState(() => _filter = filter);
  }

  void _submitSearch(String text) => _apply((
        zone: _filter.zone,
        type: _filter.type,
        state: _filter.state,
        search: text.trim(),
      ));

  Future<ConsultingList> _loadBrowsed() async {
    final zones = await _service.loadZones();
    if (mounted && !identical(zones, _zones)) setState(() => _zones = zones);
    return _service.loadQuestions(_filter);
  }

  Future<void> _ask() async {
    final isSent = await Navigator.push(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => ConsultingAskPage(
          service: _service,
          zoneId: _filter.zone,
        ),
      ),
    );
    if (!mounted || !(isSent ?? false)) return;
    setState(() {
      _showsMine = _hasShownMine = true;
      _version++;
    });
    await _mine.currentState?.reload();
  }

  void _open(ConsultingQuestion question) => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) =>
              ConsultingDetailPage(service: _service, question: question),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return XgScaffold(
      title: l10n.featureConsultingTitle,
      actions: [
        IconButton(
          tooltip: l10n.schoolSiteOpenSite,
          icon: const Icon(Icons.open_in_new_rounded),
          onPressed: () => openExternalLink(context, ConsultingService.siteUri),
        ),
      ],
      floatingButton: _zones.isEmpty
          ? null
          : FloatingActionButton.extended(
              key: const ValueKey('consulting_ask'),
              onPressed: _ask,
              icon: const Icon(Icons.edit_outlined),
              label: Text(l10n.consultingAsk),
            ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: false, label: Text(l10n.consultingAll)),
                  ButtonSegment(value: true, label: Text(l10n.consultingMine)),
                ],
                selected: {_showsMine},
                onSelectionChanged: (selection) => setState(() {
                  _showsMine = selection.first;
                  _hasShownMine |= _showsMine;
                }),
              ),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _showsMine ? 1 : 0,
              sizing: StackFit.expand,
              children: [
                Column(
                  children: [
                    _buildSearch(l10n),
                    _buildFilters(l10n),
                    Expanded(
                      child: _buildList(
                        // Another choice starts over instead of showing the
                        // old answers until the new ones are there.
                        ValueKey((_filter, _version)),
                        _loadBrowsed,
                        l10n.consultingNone,
                      ),
                    ),
                  ],
                ),
                if (_hasShownMine)
                  _buildList(_mine, _service.loadMine, l10n.consultingMineNone)
                else
                  const SizedBox.shrink(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearch(AppLocalizations l10n) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TextField(
          key: const ValueKey('consulting_search'),
          controller: _search,
          textInputAction: TextInputAction.search,
          onSubmitted: _submitSearch,
          decoration: InputDecoration(
            isDense: true,
            hintText: l10n.consultingSearchHint,
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _filter.search.isEmpty
                ? null
                : IconButton(
                    tooltip:
                        MaterialLocalizations.of(context).clearButtonTooltip,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _search.clear();
                      _submitSearch('');
                    },
                  ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      );

  Widget _buildFilters(AppLocalizations l10n) {
    Widget button(
      String title,
      String selected,
      List<SiteOption> options,
      ConsultingFilter Function(String value) change,
    ) {
      final isActive = selected != consultingAll;
      return SiteOptionButton(
        title: title,
        label: isActive
            ? options
                    .where((option) => option.value == selected)
                    .firstOrNull
                    ?.label ??
                title
            : title,
        options: [SiteOption(consultingAll, l10n.consultingAnyOption), ...options],
        selected: selected,
        isActive: isActive,
        onSelected: (value) => _apply(change(value)),
      );
    }

    final (:zone, :type, :state, :search) = _filter;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        child: Row(
          spacing: 8,
          children: [
            button(
              l10n.consultingZone,
              zone,
              _zones,
              (value) => (zone: value, type: type, state: state, search: search),
            ),
            button(
              l10n.consultingType,
              type,
              [
                for (final value in ConsultingType.values)
                  SiteOption(value.id, consultingTypeLabel(l10n, value)),
              ],
              (value) => (zone: zone, type: value, state: state, search: search),
            ),
            button(
              l10n.consultingState,
              state,
              [
                SiteOption(consultingAnswered, l10n.consultingAnswered),
                SiteOption(consultingUnanswered, l10n.consultingUnanswered),
              ],
              (value) => (zone: zone, type: type, state: value, search: search),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(
    Key key,
    Future<ConsultingList> Function() load,
    String emptyText,
  ) =>
      XgLoader<ConsultingList>(
        key: key,
        describeError: describeSiteError,
        loginHint: context.l10n.consultingNeedsLogin,
        load: load,
        builder: (context, list) => SitePagedList<ConsultingQuestion>(
          first: list.page,
          emptyText: emptyText,
          bottomPadding: 96,
          header: list.total == 0
              ? null
              : Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    context.l10n.consultingTotal(list.total),
                    textAlign: TextAlign.end,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
          itemBuilder: (context, question) => _QuestionCard(
            question: question,
            onTap: () => _open(question),
          ),
        ),
      );
}

String consultingTypeLabel(AppLocalizations l10n, ConsultingType type) =>
    switch (type) {
      ConsultingType.question => l10n.consultingTypeQuestion,
      ConsultingType.suggestion => l10n.consultingTypeSuggestion,
      ConsultingType.praise => l10n.consultingTypePraise,
      ConsultingType.complaint => l10n.consultingTypeComplaint,
    };

/// Whether the school answered, as a coloured tag.
class ConsultingStateTag extends StatelessWidget {
  const ConsultingStateTag({super.key, required this.isAnswered});

  final bool isAnswered;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return XgTag(
      isAnswered ? l10n.consultingAnswered : l10n.consultingUnanswered,
      color: isAnswered
          ? (isDark ? Colors.green.shade300 : Colors.green.shade800)
          : (isDark ? Colors.orange.shade300 : Colors.orange.shade900),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({required this.question, required this.onTap});

  final ConsultingQuestion question;
  final VoidCallback onTap;

  static String _oneLine(String html) =>
      htmlToText(html).replaceAll('\n', ' ').trim();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = _oneLine(question.html);
    final finalReply = _oneLine(question.replyHtml);
    final reply = finalReply.isEmpty
        ? _oneLine(question.firstReplyHtml)
        : finalReply;
    return XgCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (question.zone.isNotEmpty) XgTag(question.zone),
              if (question.type.isNotEmpty)
                XgTag(question.type, color: scheme.tertiary),
              ConsultingStateTag(isAnswered: question.isAnswered),
              Text(question.askedAt, style: theme.textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            question.title,
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          if (text.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
          if (reply.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                context.l10n.consultingReplyLine(question.zone, reply),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant, height: 1.5),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
