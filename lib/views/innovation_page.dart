import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/innovation_models.dart';
import '../models/site_option.dart';
import '../services/innovation_client.dart';
import '../services/njust_session.dart';
import '../services/pan_download_service.dart';
import '../services/school_http_client.dart';
import '../services/school_site_client.dart';
import '../widgets/pan_download_bar.dart';
import '../widgets/school_site_widgets.dart';
import '../widgets/student_affairs_widgets.dart';

typedef _StartDownload = void Function(Uri uri, String name);

/// Innovation projects: progress, topics to choose from and files.
class InnovationPage extends StatelessWidget {
  const InnovationPage({
    super.key,
    this.createClient = InnovationClient.new,
    this.downloads,
  });

  /// Replaced in tests.
  final InnovationClient Function(NjustSession session) createClient;
  final PanDownloadService? downloads;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return ListenableBuilder(
      listenable: controller.loginViewModel,
      // Another account must not see what was loaded before.
      builder: (context, _) => _InnovationTabs(
        key: ValueKey(controller.loginViewModel.sessionEpoch),
        createClient: () => createClient(controller.session),
        downloads: downloads,
      ),
    );
  }
}

class _InnovationTabs extends StatefulWidget {
  const _InnovationTabs({
    super.key,
    required this.createClient,
    this.downloads,
  });

  final InnovationClient Function() createClient;
  final PanDownloadService? downloads;

  @override
  State<_InnovationTabs> createState() => _InnovationTabsState();
}

class _InnovationTabsState extends State<_InnovationTabs> {
  late final InnovationClient _client = widget.createClient();
  late final PanDownloadService _downloads =
      widget.downloads ??
      PanDownloadService(createClient: createSchoolHttpClient);
  final _projects = GlobalKey<XgLoaderState<InnovationOverview>>();
  PanDownloadStatus? _download;

  @override
  void dispose() {
    _downloads.cancel();
    super.dispose();
  }

  Future<void> _startDownload(Uri uri, String name) async {
    if (_download?.isRunning ?? false) {
      return showXgMessage(context, context.l10n.panDownloadBusy);
    }
    final loginVm = AppScope.of(context).loginViewModel;
    setState(() => _download = PanDownloadStatus.running(name));
    try {
      final saved = await _downloads.download(
        createRequest: () =>
            loginVm.runWithAutoRelogin(() => _client.createDownload(uri)),
        fileName: name,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(
            () => _download = PanDownloadStatus.running(
              name,
              received: received,
              total: total,
            ),
          );
        },
      );
      if (mounted) {
        setState(() => _download = PanDownloadStatus.saved(name, saved));
      }
    } catch (e) {
      if (!mounted) return;
      final cancelled = e is PanDownloadException &&
          e.failure == PanDownloadFailure.cancelled;
      setState(
        () => _download = cancelled
            ? null
            : PanDownloadStatus.failed(name, describeSiteError(context, e)),
      );
    }
  }

  Future<void> _openSaved(SavedPanFile file) async {
    final message = context.l10n.panNoApp;
    if (!await _downloads.open(file) && mounted) {
      showXgMessage(context, message);
    }
  }

  /// What was filled in on the school's page may show up here.
  Future<void> _openSite(Uri uri) async {
    await openSchoolSite(context, _client, uri: uri);
    if (mounted) await _projects.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SiteTabs(
      title: l10n.featureInnovationTitle,
      client: _client,
      bottomBar: switch (_download) {
        null => null,
        final status => PanDownloadBar(
            status: status,
            liquidGlass:
                AppScope.of(context).settingsViewModel.settings.liquidGlass,
            onCancel: _downloads.cancel,
            onOpen: _openSaved,
            onClose: () => setState(() => _download = null),
          ),
      },
      tabs: [
        (
          label: l10n.innovationProjects,
          child: XgLoader<InnovationOverview>(
            key: _projects,
            load: _client.loadOverview,
            loginHint: l10n.schoolSiteNeedsLogin,
            describeError: describeSiteError,
            builder: (context, overview) => _OverviewList(
              overview: overview,
              onOpen: _openSite,
              onDownload: _startDownload,
            ),
          ),
        ),
        (
          label: l10n.innovationTopics,
          child: _TopicsView(client: _client, onOpen: _openSite),
        ),
        (
          label: l10n.innovationMaterials,
          child: XgLoader<List<InnovationMaterial>>(
            load: _client.loadMaterials,
            loginHint: l10n.schoolSiteNeedsLogin,
            describeError: describeSiteError,
            builder: (context, materials) => _MaterialsList(
              materials: materials,
              onDownload: _startDownload,
            ),
          ),
        ),
      ],
    );
  }
}

Color _toneColor(ColorScheme scheme, InnovationTone tone) => switch (tone) {
      InnovationTone.good => scheme.primary,
      InnovationTone.pending => scheme.tertiary,
      InnovationTone.bad => scheme.error,
      InnovationTone.neutral => scheme.outline,
    };

TextStyle? _mutedStyle(BuildContext context) {
  final theme = Theme.of(context);
  return theme.textTheme.bodySmall
      ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
}

String _join(List<String> parts) =>
    parts.where((text) => text.isNotEmpty).join(' · ');

class _OverviewList extends StatelessWidget {
  const _OverviewList({
    required this.overview,
    required this.onOpen,
    required this.onDownload,
  });

  final InnovationOverview overview;
  final ValueChanged<Uri> onOpen;
  final _StartDownload onDownload;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        if (overview.deadlines.isNotEmpty)
          XgCard(
            title: l10n.innovationDeadlines,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final deadline in overview.deadlines) ...[
                  Text(deadline.title),
                  Text(
                    _join([
                      if (deadline.end.isNotEmpty)
                        l10n.innovationPeriod(deadline.start, deadline.end),
                      deadline.batch,
                    ]),
                    style: _mutedStyle(context),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        if (overview.isPartial)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(l10n.xgPartFailed, style: _mutedStyle(context)),
          )
        else if (overview.projects.isEmpty)
          SiteEmptyText(l10n.innovationNoProjects),
        for (final project in overview.projects)
          _ProjectCard(
            project: project,
            onOpen: onOpen,
            onDownload: onDownload,
          ),
      ],
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({
    required this.project,
    required this.onOpen,
    required this.onDownload,
  });

  final InnovationProject project;
  final ValueChanged<Uri> onOpen;
  final _StartDownload onDownload;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final names = {
      InnovationStep.proposal: l10n.innovationStepProposal,
      InnovationStep.contract: l10n.innovationStepContract,
      InnovationStep.reports: l10n.innovationStepReports,
      InnovationStep.midterm: l10n.innovationStepMidterm,
      InnovationStep.conclusion: l10n.innovationStepConclusion,
    };
    return XgCard(
      title: project.name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _join([project.type, project.level, project.number, project.batch]),
            style: _mutedStyle(context),
          ),
          const SizedBox(height: 4),
          for (final step in InnovationStep.values)
            if (project.stages[step] case final stage?)
              _buildStage(context, names[step]!, stage),
        ],
      ),
    );
  }

  Widget _buildStage(BuildContext context, String name, InnovationStage stage) {
    final l10n = context.l10n;
    final done = stage.reportsDone;
    final total = stage.reportsTotal;
    final isCounted = done != null && total != null;
    final tone = isCounted
        ? (done < total ? InnovationTone.pending : InnovationTone.good)
        : stage.tone;
    final state = isCounted
        ? l10n.innovationReportCount('$done', '$total')
        : _join([
            stage.state,
            if (stage.score.isNotEmpty) l10n.innovationScore(stage.score),
          ]);
    return Row(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(name),
                if (state.isNotEmpty)
                  XgTag(
                    state,
                    color: _toneColor(Theme.of(context).colorScheme, tone),
                  ),
              ],
            ),
          ),
        ),
        if (stage.pdfUri case final uri?)
          IconButton(
            tooltip: '${l10n.innovationExport} · $name',
            icon: const Icon(Icons.download_rounded),
            onPressed: () => onDownload(uri, '$name-${project.name}.pdf'),
          ),
        if (stage.actionUri case final uri?)
          TextButton(
            onPressed: () => onOpen(uri),
            child: Text(l10n.innovationOpen),
          ),
      ],
    );
  }
}

class _TopicsView extends StatefulWidget {
  const _TopicsView({required this.client, required this.onOpen});

  final InnovationClient client;
  final Future<void> Function(Uri uri) onOpen;

  @override
  State<_TopicsView> createState() => _TopicsViewState();
}

typedef _Topics = ({
  Map<InnovationFilter, String> filters,
  InnovationTopics choices,
  SitePage<InnovationTopic> first,
});

class _TopicsViewState extends State<_TopicsView> {
  final _loader = GlobalKey<XgLoaderState<_Topics>>();
  final _search = TextEditingController();
  Map<InnovationFilter, String> _filters = const {};

  /// The filters of the list on screen.
  Map<InnovationFilter, String> _shownFilters = const {};
  bool _isBusy = false;

  /// Identifies the latest request; only its end counts.
  int _request = 0;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final request = ++_request;
    setState(() => _isBusy = true);
    await _loader.currentState?.reload();
    if (!mounted || request != _request) return;
    // The old list stays when the new one could not be loaded.
    _filters = _shownFilters;
    setState(() => _isBusy = false);
  }

  Future<_Topics> _load() async {
    final filters = _filters;
    final (choices, first) = await widget.client.loadTopics(
      name: _search.text.trim(),
      filters: filters,
    );
    return (filters: filters, choices: choices, first: first);
  }

  void _filter(InnovationFilter filter, String value) {
    if (_isBusy) return;
    _filters = {..._filters, filter: value};
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _reload(),
            decoration: InputDecoration(
              hintText: l10n.innovationSearchHint,
              prefixIcon: const Icon(Icons.search_rounded),
              isDense: true,
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        SizedBox(
          height: 4,
          child: _isBusy ? const LinearProgressIndicator() : null,
        ),
        Expanded(
          child: XgLoader<_Topics>(
            key: _loader,
            load: _load,
            onRefresh: _reload,
            onLoaded: (topics) => _filters = _shownFilters = topics.filters,
            loginHint: l10n.schoolSiteNeedsLogin,
            describeError: describeSiteError,
            builder: (context, data) {
              final (filters: _, :choices, :first) = data;
              return SitePagedList<InnovationTopic>(
                first: first,
                emptyText: l10n.innovationNoTopics,
                header: _buildFilters(context, choices),
                itemBuilder: (context, topic) => _TopicCard(
                  topic: topic,
                  onOpen: (uri) async {
                    await widget.onOpen(uri);
                    if (mounted) await _reload();
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFilters(BuildContext context, InnovationTopics choices) {
    final l10n = context.l10n;
    final names = {
      InnovationFilter.batch: l10n.innovationFilterBatch,
      InnovationFilter.type: l10n.innovationFilterType,
      InnovationFilter.level: l10n.innovationFilterLevel,
      InnovationFilter.college: l10n.innovationFilterCollege,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final MapEntry(key: filter, value: options)
                in choices.options.entries)
              _buildFilter(filter, names[filter]!, [
                for (final option in options)
                  // The site puts “please choose” here.
                  option.value.isEmpty
                      ? SiteOption('', l10n.innovationFilterAny)
                      : option,
              ], choices.chosen[filter] ?? ''),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 8),
          child: Text(
            l10n.innovationTopicCount('${choices.count}'),
            style: _mutedStyle(context),
          ),
        ),
      ],
    );
  }

  Widget _buildFilter(
    InnovationFilter filter,
    String name,
    List<SiteOption> options,
    String chosen,
  ) {
    final label =
        options.where((option) => option.value == chosen).firstOrNull?.label;
    return SiteOptionButton(
      title: name,
      label: chosen.isEmpty || label == null ? name : label,
      options: options,
      selected: chosen,
      isActive: chosen.isNotEmpty,
      onSelected: _isBusy ? null : (value) => _filter(filter, value),
    );
  }
}

class _TopicCard extends StatelessWidget {
  const _TopicCard({required this.topic, required this.onOpen});

  final InnovationTopic topic;
  final ValueChanged<Uri> onOpen;

  @override
  Widget build(BuildContext context) {
    final muted = _mutedStyle(context);
    return XgCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  topic.name,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 8),
              XgTag(
                topic.result.isEmpty ? topic.state : topic.result,
                color: _toneColor(Theme.of(context).colorScheme, topic.tone),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(_join([topic.type, topic.level, topic.subject]), style: muted),
          Text(_join([topic.college, topic.applicant]), style: muted),
          if (topic.chooseUri case final uri?)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => onOpen(uri),
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: Text(context.l10n.innovationChoose),
              ),
            ),
        ],
      ),
    );
  }
}

class _MaterialsList extends StatelessWidget {
  const _MaterialsList({required this.materials, required this.onDownload});

  final List<InnovationMaterial> materials;
  final _StartDownload onDownload;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (materials.isEmpty) SiteEmptyText(context.l10n.innovationNoMaterials),
          for (final material in materials)
            XgCard(
              title: material.title,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(material.date, style: _mutedStyle(context)),
                  for (final file in material.files)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.description_outlined),
                      title: Text(file.name),
                      trailing: const Icon(Icons.download_rounded),
                      onTap: () => onDownload(file.uri, file.name),
                    ),
                ],
              ),
            ),
        ],
      );
}
