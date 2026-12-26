import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/lab_action_models.dart';
import '../models/lab_models.dart';
import '../services/lab_client.dart';
import '../services/pan_download_service.dart';
import '../services/pdf_preview_service.dart';
import '../services/school_http_client.dart';
import '../utils/html_blocks.dart';
import '../utils/html_text.dart';
import '../viewmodels/login_view_model.dart';
import '../widgets/html_blocks_view.dart';
import '../widgets/school_site_widgets.dart';
import '../widgets/student_affairs_widgets.dart';
import 'lab_rating_page.dart';
import 'pdf_preview_page.dart';

/// What the pages behind the buttons of a lab have in common.
class LabActionContext {
  const LabActionContext({
    required this.client,
    required this.table,
    required this.task,
    required this.action,
    this.downloads,
    this.createPreview,
  });

  final LabClient client;
  final LabTable<LabTask> table;
  final LabTask task;
  final LabAction action;

  /// Replaced in tests.
  final PanDownloadService? downloads;
  final PdfPreviewService Function()? createPreview;

  /// The school's own page, until it goes back to the list of labs.
  Future<void> openOnSite(BuildContext context) => openSchoolSite(
        context,
        client,
        find: () => client.findActionPage(table, action),
        isDone: client.isTasksPage,
      );
}

/// Opens the app's page for a button, or the school's if there is none.
Future<void> openLabAction(BuildContext context, LabActionContext lab) {
  final page = switch (lab.action.kind) {
    LabActionKind.preview || LabActionKind.report => LabReportPage(lab),
    LabActionKind.messages => LabMessagesPage(lab),
    LabActionKind.rating => LabRatingPage(lab),
    null => null,
  };
  if (page == null) return lab.openOnSite(context);
  return Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => page),
  );
}

/// The frame of such a page, with a way to the school's own.
class LabActionScaffold<T> extends StatefulWidget {
  const LabActionScaffold({
    super.key,
    required this.title,
    required this.lab,
    required this.loaderKey,
    required this.load,
    required this.builder,
    this.onLoaded,
    this.bottomBar,
  });

  final String title;
  final LabActionContext lab;
  final GlobalKey<XgLoaderState<T>> loaderKey;
  final Future<T> Function() load;
  final List<Widget> Function(BuildContext context, T data) builder;
  final void Function(T data)? onLoaded;
  final Widget? bottomBar;

  @override
  State<LabActionScaffold<T>> createState() => _LabActionScaffoldState<T>();
}

class _LabActionScaffoldState<T> extends State<LabActionScaffold<T>> {
  LoginViewModel? _login;
  int? _epoch;
  ModalRoute<Object?>? _route;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    if (_login != null) return;
    _login = AppScope.of(context).loginViewModel..addListener(_leaveIfStale);
    _epoch = _login!.sessionEpoch;
  }

  @override
  void dispose() {
    _login?.removeListener(_leaveIfStale);
    super.dispose();
  }

  /// This page belongs to the list below it, which starts over when somebody
  /// signs in. That may be another student.
  void _leaveIfStale() {
    final route = _route;
    if (_login!.sessionEpoch == _epoch || route == null || !route.isActive) {
      return;
    }
    Navigator.of(context).removeRoute(route);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lab = widget.lab;
    return XgScaffold(
      title: widget.title,
      actions: [
        IconButton(
          tooltip: l10n.schoolSiteOpenSite,
          icon: const Icon(Icons.open_in_new_rounded),
          onPressed: () => lab.openOnSite(context),
        ),
      ],
      bottomBar: widget.bottomBar,
      body: XgLoader<T>(
        key: widget.loaderKey,
        load: widget.load,
        onLoaded: widget.onLoaded,
        loginHint: l10n.schoolSiteNeedsLogin,
        describeError: describeSiteError,
        onError: TextButton(
          onPressed: () => lab.openOnSite(context),
          child: Text(l10n.schoolSiteOpenSite),
        ),
        builder: (context, data) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          physics: const AlwaysScrollableScrollPhysics(),
          children: widget.builder(context, data),
        ),
      ),
    );
  }
}

class LabReportPage extends StatefulWidget {
  const LabReportPage(this.lab, {super.key});

  final LabActionContext lab;

  @override
  State<LabReportPage> createState() => _LabReportPageState();
}

class _LabReportPageState extends State<LabReportPage> with SiteDownloads {
  final _loader = GlobalKey<XgLoaderState<LabReport>>();

  LabActionContext get _lab => widget.lab;

  bool get _isPreview => _lab.action.kind == LabActionKind.preview;

  @override
  late final PanDownloadService downloads =
      _lab.downloads ??
      PanDownloadService(
        createClient: createSchoolHttpClient,
        acceptsPlainFiles: true,
      );

  void _save(LabFile file) =>
      startDownload(() => _lab.client.createDownload(file.uri), file.name);

  void _open(LabFile file) {
    if (!file.isPdf) return _save(file);
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => PdfPreviewPage(
          name: file.name,
          createRequest: () => _lab.client.createDownload(file.uri),
          downloads: _lab.downloads,
          createPreview: _lab.createPreview,
        ),
      ),
    );
  }

  Future<void> _handIn() async {
    await _lab.openOnSite(context);
    if (mounted) await _loader.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) => LabActionScaffold<LabReport>(
        title: _isPreview
            ? context.l10n.labPreviewTitle
            : context.l10n.labReportTitle,
        lab: _lab,
        loaderKey: _loader,
        load: () => _lab.client.loadReport(_lab.table, _lab.action),
        bottomBar: buildDownloadBar(context),
        builder: _buildReport,
      );

  List<Widget> _buildReport(BuildContext context, LabReport report) {
    final l10n = context.l10n;
    final task = _lab.task;
    final due = _isPreview
        ? (task.previewDue.isEmpty ? '' : l10n.labPreviewDue(task.previewDue))
        : (task.reportDue.isEmpty ? '' : l10n.labReportDue(task.reportDue));
    final head = XgCard(
      title: task.name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (due.isNotEmpty) Text(due),
          XgField(l10n.labState, report.state),
          XgField(l10n.labScore, report.score),
          XgField(l10n.labTotalScore, report.totalScore),
        ],
      ),
    );
    if (report.isEmpty) return [head, SiteEmptyText(l10n.labReportEmpty)];
    return [
      head,
      _WrittenCard(
        title: l10n.labRequirement,
        html: report.requirement,
        emptyText: l10n.labNotWritten,
      ),
      if (report.teacherFiles.isNotEmpty)
        _filesCard(l10n.labTeacherFiles, report.teacherFiles),
      if (report.body.isNotEmpty)
        _WrittenCard(title: l10n.labReportBody, html: report.body),
      _filesCard(l10n.labHandedIn, report.reports),
      if (report.otherFiles.isNotEmpty)
        _filesCard(l10n.labOtherFiles, report.otherFiles),
      const SizedBox(height: 4),
      FilledButton.tonal(
        onPressed: _handIn,
        child: Text(l10n.labSubmitOnSite),
      ),
    ];
  }

  Widget _filesCard(String title, List<LabFile> files) {
    final l10n = context.l10n;
    return XgCard(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (files.isEmpty) Text(l10n.labNotHandedIn),
          for (final file in files)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                file.isPdf
                    ? Icons.picture_as_pdf_outlined
                    : Icons.attach_file_rounded,
              ),
              title: Text(file.name),
              subtitle:
                  Text(file.isPdf ? l10n.labTapToPreview : l10n.labTapToDownload),
              trailing: IconButton(
                tooltip: l10n.labDownload,
                icon: const Icon(Icons.download_rounded),
                onPressed: () => _save(file),
              ),
              onTap: () => _open(file),
            ),
        ],
      ),
    );
  }
}

/// Something written on the page, in the app's own style.
class _WrittenCard extends StatelessWidget {
  const _WrittenCard({
    required this.title,
    required this.html,
    this.emptyText = '',
  });

  final String title;
  final String html;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final blocks = parseHtmlBlocks(html);
    final hasImages = htmlHasImages(html);
    return XgCard(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (blocks.isEmpty && !hasImages)
            Text(emptyText)
          else
            HtmlBlocksView(blocks),
          if (hasImages)
            Text(
              context.l10n.xgLayoutHint,
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
      ),
    );
  }
}

class LabMessagesPage extends StatefulWidget {
  const LabMessagesPage(this.lab, {super.key});

  final LabActionContext lab;

  @override
  State<LabMessagesPage> createState() => _LabMessagesPageState();
}

class _LabMessagesPageState extends State<LabMessagesPage> {
  final _loader = GlobalKey<XgLoaderState<LabMessages>>();

  Future<void> _openOnSite() async {
    await widget.lab.openOnSite(context);
    if (mounted) await _loader.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lab = widget.lab;
    return LabActionScaffold<LabMessages>(
      title: l10n.labMessagesTitle,
      lab: lab,
      loaderKey: _loader,
      load: () => lab.client.loadMessages(lab.table, lab.action),
      builder: (context, messages) => [
        if (messages.items.isEmpty) SiteEmptyText(l10n.labNoMessages),
        for (final item in messages.items)
          XgCard(
            onTap: _openOnSite,
            child: Column(
              children: [
                for (final (:label, :value) in item) XgField(label, value),
              ],
            ),
          ),
        const SizedBox(height: 4),
        FilledButton.tonal(
          onPressed: _openOnSite,
          child: Text(l10n.labMessageOnSite),
        ),
      ],
    );
  }
}
