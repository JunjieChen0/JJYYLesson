import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/second_transcript.dart';
import '../services/network_error.dart';
import '../services/njust_session.dart';
import '../services/pan_download_service.dart';
import '../services/second_transcript_service.dart';
import '../utils/open_external_link.dart';
import 'pan_download_bar.dart';
import 'student_affairs_widgets.dart';

String _describeError(BuildContext context, Object error) {
  final l10n = context.l10n;
  return switch (error) {
    SecondTranscriptException(:final message) => message,
    IdsLoginException(:final message) => message,
    PanDownloadException(failure: PanDownloadFailure.saveFailed) =>
      l10n.panSaveFailed,
    PanDownloadException(failure: PanDownloadFailure.incomplete) =>
      l10n.panIncomplete,
    TimeoutException() => l10n.stNetworkError,
    _ when isNetworkUnreachableError(error) => l10n.stNetworkError,
    _ => l10n.stOpenFailed,
  };
}

/// The “second transcript” tab of the scores page.
class SecondTranscriptView extends StatelessWidget {
  const SecondTranscriptView({super.key, this.downloads});

  /// Replaced in tests.
  final PanDownloadService? downloads;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final loginVm = controller.loginViewModel;
    final service = SecondTranscriptService(controller.session);
    return ListenableBuilder(
      listenable: loginVm,
      builder: (context, _) {
        if (loginVm.isDemoMode) {
          return const _TranscriptContent(transcript: SecondTranscript.demo);
        }
        if (kIsWeb) {
          return XgMessage(
            text: context.l10n.stWebHint,
            actions: [
              FilledButton.icon(
                onPressed: () =>
                    openExternalLink(context, SecondTranscriptService.siteUri),
                icon: const Icon(Icons.open_in_new_rounded),
                label: Text(context.l10n.panOpenInBrowser),
              ),
            ],
          );
        }
        return XgLoader<SecondTranscript>(
          // Another account must not see what was loaded before.
          key: ValueKey(loginVm.sessionEpoch),
          load: service.load,
          loginHint: context.l10n.stNeedsLogin,
          describeError: _describeError,
          builder: (context, transcript) => _TranscriptContent(
            transcript: transcript,
            download: PanDownloadService.isSupported
                ? _PdfDownload(service: service, downloads: downloads)
                : null,
          ),
        );
      },
    );
  }
}

class _TranscriptContent extends StatefulWidget {
  const _TranscriptContent({required this.transcript, this.download});

  final SecondTranscript transcript;
  final Widget? download;

  @override
  State<_TranscriptContent> createState() => _TranscriptContentState();
}

class _TranscriptContentState extends State<_TranscriptContent> {
  /// Null shows all years.
  String? _year;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final transcript = widget.transcript;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        _CreditsCard(transcript: transcript),
        _buildItems(l10n.stContests, transcript.contests),
        _buildItems(l10n.stLabour, transcript.labour),
        if (transcript.experiments.isNotEmpty)
          XgCard(
            title: l10n.stExperiments,
            child: Column(
              children: [
                for (final experiment in transcript.experiments)
                  _Entry(
                    name: experiment.name,
                    details: [
                      l10n.stExperimentInfo(
                        experiment.projects,
                        experiment.hours,
                      ),
                    ],
                    tag: experiment.average.isEmpty
                        ? ''
                        : l10n.stAverage(experiment.average),
                  ),
              ],
            ),
          ),
        _buildItems(l10n.stProjects, transcript.projects),
        _buildActivities(transcript.activities),
        ?widget.download,
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            l10n.stNote,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ),
      ],
    );
  }

  Widget _buildItems(String title, List<TranscriptItem> items) {
    if (items.isEmpty) return const SizedBox.shrink();
    return XgCard(
      title: title,
      child: Column(
        children: [
          for (final item in items)
            _Entry(
              name: item.name,
              details: [item.work, item.kind, item.time],
              tag: item.result,
            ),
        ],
      ),
    );
  }

  Widget _buildActivities(TranscriptActivities? activities) {
    final l10n = context.l10n;
    if (activities == null || activities.items.isEmpty) {
      return XgCard(
        title: l10n.stActivities,
        child: Text(
          activities == null ? l10n.xgPartFailed : l10n.stNoActivities,
        ),
      );
    }
    final years = {
      for (final item in activities.items)
        if (item.year.isNotEmpty) item.year,
    }.toList()
      ..sort((a, b) => b.compareTo(a));
    // A refresh may have removed the chosen year.
    final year = years.contains(_year) ? _year : null;
    return XgCard(
      title: l10n.stActivities,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (years.length > 1)
            Wrap(
              spacing: 8,
              children: [
                for (final option in [null, ...years])
                  ChoiceChip(
                    label: Text(option ?? l10n.stAllYears),
                    selected: option == year,
                    onSelected: (_) => setState(() => _year = option),
                  ),
              ],
            ),
          for (final item in activities.items)
            if (year == null || item.year == year)
              _Entry(
                name: item.name,
                details: [
                  item.kind,
                  if (item.year.isNotEmpty) l10n.stYear(item.year),
                ],
                tag: l10n.stHours(item.hours),
              ),
        ],
      ),
    );
  }
}

/// Total credits, the school's rating and the way to the next level.
class _CreditsCard extends StatelessWidget {
  const _CreditsCard({required this.transcript});

  final SecondTranscript transcript;

  static String _format(double credits) {
    final text = credits.toStringAsFixed(2);
    return text.endsWith('0') ? text.substring(0, text.length - 1) : text;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final names = {
      TranscriptLevel.pass: l10n.stLevelPass,
      TranscriptLevel.good: l10n.stLevelGood,
      TranscriptLevel.excellent: l10n.stLevelExcellent,
    };
    final next = transcript.nextLevel;
    final hours = transcript.activities?.totalHours ?? '';
    var reached = 0.0;
    return XgCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.stCredits,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              if (transcript.rating.isNotEmpty) XgTag(transcript.rating),
            ],
          ),
          Text(
            _format(transcript.credits),
            style: theme.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: (transcript.credits / TranscriptLevel.excellent.credits)
                .clamp(0.0, 1.0),
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: 4),
          // Each label ends where its level lies on the bar.
          Row(
            children: [
              for (final level in TranscriptLevel.values)
                Expanded(
                  flex: () {
                    final width = level.credits - reached;
                    reached = level.credits;
                    return width.round();
                  }(),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        '${names[level]} ${level.credits.toStringAsFixed(1)}',
                        style: muted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            [
              next == null
                  ? l10n.stTopReached
                  : l10n.stToNext(
                      _format(next.credits - transcript.credits),
                      names[next]!,
                    ),
              if (hours.isNotEmpty) l10n.stTotalHours(hours),
            ].join(' · '),
            style: muted,
          ),
        ],
      ),
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({required this.name, required this.details, this.tag = ''});

  final String name;
  final List<String> details;
  final String tag;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final detail = details.where((text) => text.isNotEmpty).join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name),
                if (detail.isNotEmpty)
                  Text(
                    detail,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          if (tag.isNotEmpty) ...[
            const SizedBox(width: 8),
            // Long results wrap instead of squeezing out the name.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: XgTag(tag),
            ),
          ],
        ],
      ),
    );
  }
}

/// Saves the school's PDF to the phone.
class _PdfDownload extends StatefulWidget {
  const _PdfDownload({required this.service, this.downloads});

  final SecondTranscriptService service;
  final PanDownloadService? downloads;

  @override
  State<_PdfDownload> createState() => _PdfDownloadState();
}

class _PdfDownloadState extends State<_PdfDownload> {
  late final PanDownloadService _downloads =
      widget.downloads ?? PanDownloadService();
  PanDownloadStatus? _status;

  @override
  void dispose() {
    _downloads.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    final loginVm = AppScope.of(context).loginViewModel;
    final name = context.l10n.stFileName;
    setState(() => _status = PanDownloadStatus.running(name));
    try {
      final saved = await _downloads.download(
        createRequest: () =>
            loginVm.runWithAutoRelogin(widget.service.createPdfRequest),
        fileName: name,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(
            () => _status = PanDownloadStatus.running(
              name,
              received: received,
              total: total,
            ),
          );
        },
      );
      if (mounted) {
        setState(() => _status = PanDownloadStatus.saved(name, saved));
      }
    } catch (e) {
      if (!mounted) return;
      final cancelled = e is PanDownloadException &&
          e.failure == PanDownloadFailure.cancelled;
      setState(
        () => _status = cancelled
            ? null
            : PanDownloadStatus.failed(name, _describeError(context, e)),
      );
    }
  }

  Future<void> _open(SavedPanFile file) async {
    final message = context.l10n.panNoApp;
    if (!await _downloads.open(file) && mounted) {
      showXgMessage(context, message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _status;
    if (status == null) {
      return OutlinedButton.icon(
        key: const ValueKey('transcript_download'),
        onPressed: _start,
        icon: const Icon(Icons.download_rounded),
        label: Text(context.l10n.stDownload),
      );
    }
    return PanDownloadBar(
      status: status,
      liquidGlass: AppScope.of(context).settingsViewModel.settings.liquidGlass,
      onCancel: _downloads.cancel,
      onOpen: _open,
      onClose: () => setState(() => _status = null),
    );
  }
}
