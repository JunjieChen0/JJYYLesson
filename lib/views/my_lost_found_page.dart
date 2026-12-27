import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/lost_found_item.dart';
import '../services/njust_ehall_service.dart';
import '../widgets/school_site_widgets.dart';
import '../widgets/student_affairs_widgets.dart';
import 'lost_found_publish_page.dart';

/// What the user has posted. Pops with true if some of it was deleted.
class MyLostFoundPage extends StatefulWidget {
  const MyLostFoundPage({
    super.key,
    required this.ehall,
    required this.postType,
  });

  final NjustEhallService ehall;
  final LostFoundPostType postType;

  @override
  State<MyLostFoundPage> createState() => _MyLostFoundPageState();
}

class _MyLostFoundPageState extends State<MyLostFoundPage> {
  /// Nobody posts more than this.
  static const _pageSize = 100;

  final _loaders = {
    for (final type in LostFoundPostType.values)
      type: GlobalKey<XgLoaderState<LostFoundPageResult>>(),
  };
  late LostFoundPostType _postType = widget.postType;
  bool _hasDeleted = false;
  bool _deleting = false;

  /// Keeps a quick second tap from asking again.
  bool _asking = false;

  Future<void> _delete(LostFoundItem item) async {
    if (_asking || _deleting) return;
    _asking = true;
    final l10n = context.l10n;
    final isConfirmed = await confirmLostFound(
      context,
      title: l10n.lostFoundDeleteConfirm(item.title),
      body: l10n.lostFoundDeleteBody,
      action: MaterialLocalizations.of(context).deleteButtonTooltip,
    );
    _asking = false;
    if (!isConfirmed || !mounted) return;
    setState(() => _deleting = true);
    try {
      final isDeleted = await AppScope.of(context)
          .loginViewModel
          .runWithAutoRelogin(() => widget.ehall.deleteMyItem(item));
      if (!mounted) return;
      _hasDeleted |= isDeleted;
      showXgMessage(
        context,
        isDeleted ? l10n.lostFoundDeleted : l10n.lostFoundDeleteFailed,
      );
      await _loaders[item.postType]!.currentState?.reload();
    } catch (e) {
      if (mounted) showXgMessage(context, describeSiteError(context, e));
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_deleting) Navigator.pop(context, _hasDeleted);
      },
      child: XgScaffold(
        title: l10n.lostFoundMine,
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: SegmentedButton<LostFoundPostType>(
                segments: [
                  for (final type in LostFoundPostType.values)
                    ButtonSegment(value: type, label: Text(type.label)),
                ],
                selected: {_postType},
                onSelectionChanged: (value) =>
                    setState(() => _postType = value.single),
              ),
            ),
            Expanded(
              child: XgLoader<LostFoundPageResult>(
                key: _loaders[_postType],
                describeError: describeSiteError,
                loginHint: l10n.lostFound9,
                load: () => widget.ehall.fetchMyItems(
                  postType: _postType,
                  pageSize: _pageSize,
                ),
                builder: _buildItems,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItems(BuildContext context, LostFoundPageResult result) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        if (result.items.isEmpty)
          Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              l10n.lostFoundMineEmpty(_postType.label),
              textAlign: TextAlign.center,
            ),
          ),
        for (final item in result.items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: XgCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.title, style: textTheme.titleSmall),
                        if (item.description.isNotEmpty)
                          Text(
                            item.description,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        Text(
                          [
                            if (item.categoryLabel.isNotEmpty)
                              item.categoryLabel,
                            if (item.statusLabel.isNotEmpty) item.statusLabel,
                            item.publishTime,
                          ].join(' · '),
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: ValueKey('lost_found_delete_${item.wid}'),
                    tooltip:
                        MaterialLocalizations.of(context).deleteButtonTooltip,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: _deleting ? null : () => _delete(item),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
