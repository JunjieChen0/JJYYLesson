import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../models/consulting.dart';
import '../services/consulting_service.dart';
import '../utils/html_blocks.dart';
import '../utils/html_text.dart';
import '../utils/open_external_link.dart';
import '../widgets/html_blocks_view.dart';
import '../widgets/school_photo_viewer.dart';
import '../widgets/student_affairs_widgets.dart';
import 'consulting_page.dart';

/// One question with everything the school answered.
class ConsultingDetailPage extends StatefulWidget {
  const ConsultingDetailPage({
    super.key,
    required this.service,
    required this.question,
  });

  final ConsultingService service;
  final ConsultingQuestion question;

  @override
  State<ConsultingDetailPage> createState() => _ConsultingDetailPageState();
}

class _ConsultingDetailPageState extends State<ConsultingDetailPage> {
  late final ConsultingQuestion _question = widget.question;
  late final _text = _parse(_question.html);
  late final _wish = _parse(_question.wishHtml);
  late final _firstReply = _parse(_question.firstReplyHtml);
  late final _reply = _parse(_question.replyHtml);
  late final Future<List<Uint8List>> _photos = _loadPhotos();

  /// Written as plain text with line breaks, or in an editor as HTML.
  static List<HtmlBlock> _parse(String html) => parseHtmlBlocks(
        html.contains(RegExp(r'<(?:p|div|br|table|li)\b'))
            ? html
            : html.replaceAll('\n', '<br>'),
      );

  Future<List<Uint8List>> _loadPhotos() async {
    if (_question.photoToken.isEmpty) return const [];
    final ehall = widget.service.ehall;
    final photos = <Uint8List>[];
    try {
      for (final url in await ehall.fetchAttachmentUrls(_question.photoToken)) {
        final photo = await ehall.fetchItemPhotoBytes(url);
        if (photo != null) photos.add(photo);
      }
    } catch (_) {
      // The text matters more; what is missing is said below it.
    }
    return photos;
  }

  bool get _hasPicturesInText => [
        _question.html,
        _question.wishHtml,
        _question.firstReplyHtml,
        _question.replyHtml,
      ].any(htmlHasImages);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return XgScaffold(
      title: l10n.consultingDetail,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (_question.zone.isNotEmpty) XgTag(_question.zone),
              if (_question.type.isNotEmpty)
                XgTag(_question.type, color: theme.colorScheme.tertiary),
              ConsultingStateTag(isAnswered: _question.isAnswered),
              Text(_question.askedAt, style: theme.textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 8),
          SelectableText(
            _question.title,
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          XgCard(
            title: l10n.consultingText,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                HtmlBlocksView(_text),
                if (_question.photoToken.isNotEmpty) _buildPhotos(l10n),
              ],
            ),
          ),
          if (_wish.isNotEmpty)
            XgCard(title: l10n.consultingWish, child: HtmlBlocksView(_wish)),
          if (_firstReply.isNotEmpty)
            XgCard(
              title: l10n.consultingFirstReply,
              child: HtmlBlocksView(_firstReply),
            ),
          if (_reply.isNotEmpty)
            XgCard(
              title: l10n.consultingReply,
              child: HtmlBlocksView(_reply),
            ),
          if (_question.isAnswered)
            Text(
              [_question.zone, _question.repliedAt]
                  .where((text) => text.isNotEmpty)
                  .join(' · '),
              textAlign: TextAlign.end,
              style: theme.textTheme.bodySmall,
            )
          else
            Text(l10n.consultingNoReply, style: theme.textTheme.bodySmall),
          if (_hasPicturesInText)
            TextButton(
              onPressed: () =>
                  openExternalLink(context, ConsultingService.siteUri),
              child: Text(l10n.consultingPicturesOnSite),
            ),
        ],
      ),
    );
  }

  Widget _buildPhotos(AppLocalizations l10n) => FutureBuilder(
        future: _photos,
        builder: (context, snapshot) {
          final photos = snapshot.data;
          if (photos == null) {
            return const Padding(
              padding: EdgeInsets.all(8),
              child: CircularProgressIndicator(),
            );
          }
          if (photos.isEmpty) return Text(l10n.consultingPhotosFailed);
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final photo in photos)
                InkWell(
                  onTap: () => showSchoolPhoto(context, photo),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      photo,
                      width: 104,
                      height: 104,
                      cacheWidth: 312,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
            ],
          );
        },
      );
}
