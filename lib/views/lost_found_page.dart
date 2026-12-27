import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/app_scope.dart';
import '../models/lost_found_item.dart';
import '../services/gallery_saver_service.dart';
import '../services/njust_ehall_service.dart';
import '../services/njust_session.dart';
import '../widgets/liquid_glass.dart';
import 'login_page.dart';
import 'lost_found_publish_page.dart';
import 'my_lost_found_page.dart';
import '../l10n/l10n.dart';
import '../widgets/donate_action_button.dart';

class LostFoundPage extends StatefulWidget {
  const LostFoundPage({super.key});

  @override
  State<LostFoundPage> createState() => _LostFoundPageState();
}

class _LostFoundPageState extends State<LostFoundPage> {
  final _searchCtrl = TextEditingController();
  late final NjustEhallService _ehall;

  LostFoundPostType _postType = LostFoundPostType.found;
  List<LostFoundCategory> _categories = LostFoundCategory.defaultCategories;
  String _selectedCategoryId = 'all';

  List<LostFoundItem> _items = const [];
  int _pageNumber = 1;
  int _total = 0;
  bool _hasMore = false;
  bool _loading = false;
  bool _loadingMore = false;
  bool _needsLogin = false;
  String? _errorMessage;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final controller = AppScope.of(context);
    _ehall = NjustEhallService(controller.session);
    if (controller.loginViewModel.hasSessionCookies) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadInitial();
      });
    } else {
      _needsLogin = true;
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    final controller = AppScope.of(context);
    if (!controller.loginViewModel.hasSessionCookies) {
      setState(() => _needsLogin = true);
      return;
    }
    setState(() {
      _loading = true;
      _needsLogin = false;
      _errorMessage = null;
    });
    try {
      final cats = await controller.loginViewModel
          .runWithAutoRelogin(_ehall.fetchCategories);
      final res = await controller.loginViewModel.runWithAutoRelogin(
        () => _ehall.fetchItems(
          postType: _postType,
          itemType: _selectedCategoryId,
          searchText: _searchCtrl.text,
          pageNumber: 1,
          pageSize: 15,
        ),
      );
      if (!mounted) return;
      setState(() {
        _categories = cats;
        if (!_categories.any((c) => c.id == _selectedCategoryId)) {
          _selectedCategoryId = 'all';
        }
        _items = res.items;
        _pageNumber = res.pageNumber;
        _total = res.total;
        _hasMore = res.hasMore;
        _loading = false;
      });
    } on IdsLoginException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _needsLogin = true;
        _errorMessage = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorMessage = context.l10n.lostFound0(e);
      });
    }
  }

  Future<void> _fetchPage({required int page}) async {
    final loginVm = AppScope.of(context).loginViewModel;
    if (page == 1) {
      setState(() {
        _loading = true;
        _needsLogin = false;
        _errorMessage = null;
      });
    } else {
      setState(() => _loadingMore = true);
    }

    try {
      final res = await loginVm.runWithAutoRelogin(
        () => _ehall.fetchItems(
          postType: _postType,
          itemType: _selectedCategoryId,
          searchText: _searchCtrl.text,
          pageNumber: page,
          pageSize: 15,
        ),
      );
      if (!mounted) return;
      setState(() {
        _items = page == 1 ? res.items : [..._items, ...res.items];
        _pageNumber = res.pageNumber;
        _total = res.total;
        _hasMore = res.hasMore;
        _loading = false;
        _loadingMore = false;
      });
    } on IdsLoginException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        _needsLogin = true;
        _errorMessage = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        _errorMessage = context.l10n.lostFound1(e);
      });
    }
  }

  Future<void> _openLogin() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const LoginPage(isGate: false)),
    );
    if (mounted && AppScope.of(context).loginViewModel.hasSessionCookies) {
      await _loadInitial();
    }
  }

  Future<void> _openPublish() async {
    final isPublished = await Navigator.push(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => LostFoundPublishPage(
          ehall: _ehall,
          postType: _postType,
          categories: _categories,
        ),
      ),
    );
    if (mounted && (isPublished ?? false)) await _fetchPage(page: 1);
  }

  Future<void> _openMine() async {
    final hasDeleted = await Navigator.push(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => MyLostFoundPage(ehall: _ehall, postType: _postType),
      ),
    );
    if (mounted && (hasDeleted ?? false)) await _fetchPage(page: 1);
  }

  Future<void> _openWebPortal() async {
    await launchUrl(
      NjustEhallService.swzlWebPortalUri,
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    final settingsVm = AppScope.of(context).settingsViewModel;
    final scheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: settingsVm,
      builder: (context, _) {
        final liquidGlass = settingsVm.settings.liquidGlass;

        return Stack(
          fit: StackFit.expand,
          children: [
            if (liquidGlass) const LiquidGlassBackdrop(),
            Scaffold(
              backgroundColor: liquidGlass ? Colors.transparent : null,
              appBar: AppBar(
                flexibleSpace:
                    liquidGlass ? const LiquidGlassAppBarBackground() : null,
                title: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(context.l10n.lostFound2),
                ),
                actions: [
                  if (!_needsLogin)
                    IconButton(
                      key: const ValueKey('lost_found_mine'),
                      tooltip: context.l10n.lostFoundMine,
                      icon: const Icon(Icons.person_search_outlined),
                      onPressed: _openMine,
                    ),
                  IconButton(
                    tooltip: context.l10n.lostFound3,
                    icon: const Icon(Icons.open_in_new_rounded),
                    onPressed: _openWebPortal,
                  ),
                  IconButton(
                    tooltip: context.l10n.lostFound4,
                    icon: const Icon(Icons.refresh_rounded),
                    onPressed: _loading ? null : _loadInitial,
                  ),
                  const DonateActionButton(),
                ],
              ),
              floatingActionButton: _needsLogin
                  ? null
                  : FloatingActionButton.extended(
                      key: const ValueKey('lost_found_publish'),
                      onPressed: _openPublish,
                      icon: const Icon(Icons.edit_outlined),
                      label: Text(context.l10n.lostFoundPublish),
                    ),
              body: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(16, 8, 16, 6),
                    child: Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<LostFoundPostType>(
                            showSelectedIcon: false,
                            segments: [
                              ButtonSegment(
                                value: LostFoundPostType.found,
                                icon: Icon(Icons.volunteer_activism_outlined),
                                label: Text(context.l10n.lostFound5),
                              ),
                              ButtonSegment(
                                value: LostFoundPostType.lost,
                                icon: Icon(Icons.search_off_outlined),
                                label: Text(context.l10n.lostFound6),
                              ),
                            ],
                            selected: {_postType},
                            onSelectionChanged: (sel) {
                              setState(() => _postType = sel.first);
                              if (!_needsLogin) _fetchPage(page: 1);
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _searchCtrl,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (_) {
                            if (!_needsLogin) _fetchPage(page: 1);
                          },
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: context.l10n.lostFound7,
                            prefixIcon: const Icon(Icons.search, size: 19),
                            suffixIcon: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_searchCtrl.text.isNotEmpty)
                                  IconButton(
                                    icon: const Icon(Icons.clear, size: 18),
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      setState(() {});
                                      if (!_needsLogin) _fetchPage(page: 1);
                                    },
                                  ),
                                TextButton(
                                  onPressed: _loading || _needsLogin
                                      ? null
                                      : () => _fetchPage(page: 1),
                                  child: Text(context.l10n.lostFound8),
                                ),
                              ],
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 42,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: _categories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 6),
                      itemBuilder: (context, idx) {
                        final cat = _categories[idx];
                        return ChoiceChip(
                          label: Text(
                            cat.id == 'all'
                                ? context.l10n.lostFoundAllTypes
                                : cat.name,
                          ),
                          selected: cat.id == _selectedCategoryId,
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) {
                            setState(() => _selectedCategoryId = cat.id);
                            if (!_needsLogin) _fetchPage(page: 1);
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: _buildBody(context, liquidGlass, scheme),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    bool liquidGlass,
    ColorScheme scheme,
  ) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_needsLogin) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          LiquidGlassCard(
            enabled: liquidGlass,
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 42,
                  color: scheme.primary,
                ),
                const SizedBox(height: 10),
                Text(
                  _errorMessage ?? context.l10n.lostFound9,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _openLogin,
                  icon: const Icon(Icons.login_rounded),
                  label: Text(context.l10n.lostFound10),
                ),
              ],
            ),
          ),
        ],
      );
    }
    if (_errorMessage != null && _items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          LiquidGlassCard(
            enabled: liquidGlass,
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Text(_errorMessage!, style: TextStyle(color: scheme.error)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _loadInitial,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(context.l10n.lostFound11),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: _openWebPortal,
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: Text(context.l10n.lostFound12),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    }
    if (_items.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _fetchPage(page: 1),
        child: ListView(
          padding: const EdgeInsets.all(32),
          children: [
            Center(
              child: Text(
                context.l10n.lostFound13(_postType.label),
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _fetchPage(page: 1),
      child: ListView.builder(
        // Room for the button above the last item.
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
        itemCount: _items.length + (_hasMore ? 1 : 1),
        itemBuilder: (context, idx) {
          if (idx == _items.length) {
            if (_hasMore) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: OutlinedButton(
                    onPressed: _loadingMore
                        ? null
                        : () => _fetchPage(page: _pageNumber + 1),
                    child: _loadingMore
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(context.l10n.lostFound14(_items.length, _total)),
                  ),
                ),
              );
            }
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Center(
                child: Text(
                  context.l10n.lostFound15(_total, _postType.label),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ),
            );
          }

          final item = _items[idx];
          return LiquidGlassCard(
            enabled: liquidGlass,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => _openDetail(item),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _AuthItemThumbnail(
                      ehall: _ehall,
                      photoToken: item.photoToken,
                      width: 72,
                      height: 72,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          if (item.description.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              item.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: _postType == LostFoundPostType.found
                                      ? scheme.primaryContainer
                                      : scheme.tertiaryContainer,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  _postType.label,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: _postType == LostFoundPostType.found
                                        ? scheme.onPrimaryContainer
                                        : scheme.onTertiaryContainer,
                                  ),
                                ),
                              ),
                              if (item.categoryLabel.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    item.categoryLabel,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              if (item.statusLabel.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.secondaryContainer,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    item.statusLabel,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: scheme.onSecondaryContainer,
                                    ),
                                  ),
                                ),
                              if (item.pickupLocation.isNotEmpty ||
                                  item.place.isNotEmpty)
                                Text(
                                  item.pickupLocation.isNotEmpty
                                      ? item.pickupLocation
                                      : item.place,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        fontSize: 11,
                                        color: scheme.primary,
                                      ),
                                ),
                              Text(
                                item.publishTime,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      fontSize: 11,
                                      color: scheme.onSurfaceVariant,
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
          );
        },
      ),
    );
  }

  Future<void> _openDetail(LostFoundItem item) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _LostFoundDetailSheet(item: item, ehall: _ehall),
    );
  }
}

class _AuthItemThumbnail extends StatefulWidget {
  const _AuthItemThumbnail({
    required this.ehall,
    required this.photoToken,
    required this.width,
    required this.height,
    this.enablePreviewOnTap = false,
  });

  final NjustEhallService ehall;
  final String photoToken;
  final double width;
  final double height;
  final bool enablePreviewOnTap;

  @override
  State<_AuthItemThumbnail> createState() => _AuthItemThumbnailState();
}

class _AuthItemThumbnailState extends State<_AuthItemThumbnail> {
  Future<Uint8List?>? _future;
  Uint8List? _loadedBytes;

  @override
  void initState() {
    super.initState();
    _initFuture();
  }

  @override
  void didUpdateWidget(covariant _AuthItemThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photoToken != widget.photoToken) {
      _loadedBytes = null;
      _initFuture();
    }
  }

  void _initFuture() {
    final t = widget.photoToken.trim();
    if (t.isEmpty || t.toLowerCase() == 'null') {
      _future = null;
    } else {
      _future = widget.ehall.fetchItemPhotoBytes(t).then((bytes) {
        _loadedBytes = bytes;
        return bytes;
      });
    }
  }

  void _openFullScreenPhoto(BuildContext context, Uint8List bytes) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (dialogCtx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            InteractiveViewer(
              minScale: 1.0,
              maxScale: 5.0,
              child: Center(
                child: Image.memory(bytes, fit: BoxFit.contain),
              ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: SafeArea(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton.filledTonal(
                      tooltip: context.l10n.lostFound16,
                      icon: const Icon(Icons.download_rounded),
                      onPressed: () async {
                        final res = await GallerySaverService.saveImage(
                          bytes: bytes,
                          fileName:
                              'jjyy_swzl_${DateTime.now().millisecondsSinceEpoch}.jpg',
                        );
                        if (dialogCtx.mounted) {
                          ScaffoldMessenger.of(dialogCtx).showSnackBar(
                            SnackBar(content: Text(res.message)),
                          );
                        }
                      },
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: context.l10n.lostFound17,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.of(dialogCtx).pop(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: widget.width,
        height: widget.height,
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.65),
        child: _future == null
            ? Icon(Icons.inventory_2_outlined, color: scheme.outline)
            : FutureBuilder<Uint8List?>(
                future: _future,
                builder: (context, snapshot) {
                  final bytes = snapshot.data ?? _loadedBytes;
                  if (bytes != null && bytes.isNotEmpty) {
                    final img = Image.memory(bytes, fit: BoxFit.cover);
                    if (!widget.enablePreviewOnTap) return img;
                    return GestureDetector(
                      onTap: () => _openFullScreenPhoto(context, bytes),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          img,
                          Positioned(
                            right: 6,
                            bottom: 6,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.zoom_in_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return Icon(
                    Icons.image_outlined,
                    color: scheme.outline,
                  );
                },
              ),
      ),
    );
  }
}

class _LostFoundDetailSheet extends StatefulWidget {
  const _LostFoundDetailSheet({required this.item, required this.ehall});

  final LostFoundItem item;
  final NjustEhallService ehall;

  @override
  State<_LostFoundDetailSheet> createState() => _LostFoundDetailSheetState();
}

class _LostFoundDetailSheetState extends State<_LostFoundDetailSheet> {
  late LostFoundItem _detail;
  bool _loading = true;
  bool _copied = false;

  @override
  void initState() {
    super.initState();
    _detail = widget.item;
    _load();
  }

  Future<void> _load() async {
    try {
      final enriched = await widget.ehall.fetchItemDetail(widget.item);
      if (!mounted) return;
      setState(() {
        _detail = enriched;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final photoSources = _detail.attachmentUrls.isNotEmpty
        ? _detail.attachmentUrls
        : (_detail.hasValidPhoto ? [_detail.photoToken] : const <String>[]);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _detail.categoryLabel.isNotEmpty
                          ? _detail.categoryLabel
                          : _detail.postType.label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  if (_detail.statusLabel.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _detail.statusLabel,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSecondaryContainer,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (_loading)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                _detail.title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                context.l10n.lostFound18(_detail.publishTime),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
              if (photoSources.isNotEmpty) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 160,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: photoSources.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, idx) => _AuthItemThumbnail(
                      ehall: widget.ehall,
                      photoToken: photoSources[idx],
                      width: 210,
                      height: 160,
                      enablePreviewOnTap: true,
                    ),
                  ),
                ),
              ],
              if (_detail.description.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(context.l10n.lostFound19, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(_detail.description),
              ],
              const SizedBox(height: 12),
              if (_detail.pickupLocation.isNotEmpty)
                _infoRow(context.l10n.lostFound20, _detail.pickupLocation),
              if (_detail.place.isNotEmpty) _infoRow(context.l10n.lostFound21, _detail.place),
              if (_detail.cardName.isNotEmpty)
                _infoRow(context.l10n.lostFound22, _detail.cardName),
              if (_detail.cardNumber.isNotEmpty)
                _infoRow(context.l10n.lostFound23, _detail.cardNumber),
              if (_detail.contactName.isNotEmpty)
                _infoRow(context.l10n.lostFound24, _detail.contactName),
              if (_detail.contactInfo.isNotEmpty)
                _infoRow(
                  _detail.contactType.isNotEmpty
                      ? _detail.contactType
                      : context.l10n.lostFound25,
                  _detail.contactInfo,
                ),
              if (_copied) ...[
                const SizedBox(height: 6),
                Text(
                  context.l10n.lostFound26,
                  style: TextStyle(fontSize: 12.5, color: scheme.primary),
                ),
              ],
              const SizedBox(height: 14),
              if (_detail.contactInfo.isNotEmpty)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: _detail.contactInfo),
                      );
                      if (mounted) setState(() => _copied = true);
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: Text(context.l10n.lostFound27(_detail.contactInfo)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
