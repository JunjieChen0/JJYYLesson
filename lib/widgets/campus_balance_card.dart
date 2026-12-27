import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/campus_balance_service.dart';
import '../services/network_error.dart';
import '../services/njust_session.dart';
import 'liquid_glass.dart';
import '../l10n/l10n.dart';

/// 功能页顶部的一卡通 / 校园网余额卡片。
///
/// 数据来自 ehall2 门户「个人数据」卡片；未登录时提示登录，演示模式显示示例值。
class CampusBalanceCard extends StatefulWidget {
  const CampusBalanceCard({
    super.key,
    required this.fetch,
    required this.isAuthenticated,
    required this.isDemoMode,
    required this.liquidGlass,
    this.sessionEpoch = 0,
    this.cacheKey = '',
    this.onRelogin,
    this.loadDiskCache,
    this.saveDiskCache,
    this.onFetchError,
    this.footer,
  });

  final Future<CampusBalances> Function() fetch;
  final bool isAuthenticated;
  final bool isDemoMode;
  final bool liquidGlass;
  final int sessionEpoch;
  final String cacheKey;
  final VoidCallback? onRelogin;
  final Future<({CampusBalances balances, DateTime cachedAt})?> Function()?
      loadDiskCache;
  final Future<void> Function(CampusBalances balances)? saveDiskCache;

  /// Called with the raw error whenever a fetch fails, so it can be logged.
  final void Function(Object error, StackTrace stack)? onFetchError;

  /// A further line below the balances.
  final Widget? footer;

  /// User-facing text for a fetch failure that is neither an expired login
  /// nor a [FormatException] from the portal API.
  static String describeFetchError(AppLocalizations l10n, Object error) {
    if (error is TimeoutException) return l10n.campusBalanceTimeout;
    if (isNetworkUnreachableError(error)) {
      return l10n.campusBalanceUnreachable;
    }
    return l10n.campusBalanceParseError(error.runtimeType.toString());
  }

  /// 切换页面后重新进入时沿用的结果，避免每次重建都请求。
  static CampusBalances? _cached;
  static DateTime? _cachedAt;
  static String _cachedKey = '';
  static bool _cachedNetworkFromCache = false;
  static const Duration cacheTtl = Duration(minutes: 10);

  static const CampusBalances demoBalances = CampusBalances(
    card: BalanceItem(amount: 52.3, note: '演示数据'),
    network: BalanceItem(amount: 30, note: '演示数据'),
  );

  @visibleForTesting
  static void clearCache() {
    _cached = null;
    _cachedAt = null;
    _cachedKey = '';
    _cachedNetworkFromCache = false;
  }

  @override
  State<CampusBalanceCard> createState() => _CampusBalanceCardState();
}

class _CampusBalanceCardState extends State<CampusBalanceCard> {
  CampusBalances? _data;
  String? _error;
  bool _authExpired = false;
  bool _loading = false;
  bool _networkFromCache = false;

  @override
  void initState() {
    super.initState();
    if (CampusBalanceCard._cachedKey == widget.cacheKey) {
      _data = CampusBalanceCard._cached;
      _networkFromCache = CampusBalanceCard._cachedNetworkFromCache;
    }
    _scheduleInitLoad();
  }

  @override
  void didUpdateWidget(CampusBalanceCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final authOrAccountChanged =
        oldWidget.isAuthenticated != widget.isAuthenticated ||
            oldWidget.isDemoMode != widget.isDemoMode ||
            oldWidget.cacheKey != widget.cacheKey;
    if (authOrAccountChanged) {
      if (!widget.isAuthenticated || oldWidget.cacheKey != widget.cacheKey) {
        CampusBalanceCard.clearCache();
      }
      _data = CampusBalanceCard._cachedKey == widget.cacheKey
          ? CampusBalanceCard._cached
          : null;
      _networkFromCache = CampusBalanceCard._cachedKey == widget.cacheKey
          ? CampusBalanceCard._cachedNetworkFromCache
          : false;
      _error = null;
      _authExpired = false;
      _scheduleInitLoad();
      return;
    }

    if (oldWidget.sessionEpoch != widget.sessionEpoch &&
        widget.isAuthenticated &&
        !widget.isDemoMode) {
      _error = null;
      _authExpired = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
    }
  }

  void _scheduleInitLoad() {
    if (!widget.isAuthenticated || widget.isDemoMode) return;
    // 首帧之后再读取磁盘缓存或发起网络请求，避免在 build/initState 同步修改状态。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _initLoadAfterFrame();
    });
  }

  Future<void> _initLoadAfterFrame() async {
    if (!mounted || !widget.isAuthenticated || widget.isDemoMode) return;
    if (_data == null && widget.loadDiskCache != null) {
      final key = widget.cacheKey;
      try {
        final disk = await widget.loadDiskCache!();
        if (!mounted || widget.cacheKey != key || !widget.isAuthenticated) {
          return;
        }
        if (disk != null) {
          CampusBalanceCard._cached = disk.balances;
          CampusBalanceCard._cachedAt = disk.cachedAt;
          CampusBalanceCard._cachedKey = key;
          CampusBalanceCard._cachedNetworkFromCache = false;
          setState(() {
            _data = disk.balances;
            _networkFromCache = false;
          });
        }
      } catch (_) {}
    }

    final at = CampusBalanceCard._cachedAt;
    if (_data != null &&
        CampusBalanceCard._cachedKey == widget.cacheKey &&
        at != null &&
        DateTime.now().difference(at) < CampusBalanceCard.cacheTtl) {
      return;
    }
    if (mounted) {
      await _load();
    }
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
      _authExpired = false;
    });
    final key = widget.cacheKey;
    try {
      var previous = _data;
      if (previous == null && widget.loadDiskCache != null) {
        try {
          final disk = await widget.loadDiskCache!();
          if (mounted && widget.cacheKey == key && disk != null) {
            previous = disk.balances;
            setState(() => _data ??= disk.balances);
          }
        } catch (_) {}
      }
      final fresh = await widget.fetch();
      final preservedNetwork = fresh.network ?? previous?.network;
      final merged = CampusBalances(
        card: fresh.card ?? previous?.card,
        network: preservedNetwork,
      );
      final networkFromCache = fresh.network == null && preservedNetwork != null;
      CampusBalanceCard._cached = merged;
      CampusBalanceCard._cachedAt = DateTime.now();
      CampusBalanceCard._cachedKey = key;
      CampusBalanceCard._cachedNetworkFromCache = networkFromCache;
      unawaited(widget.saveDiskCache?.call(merged));
      if (mounted) {
        setState(() {
          _data = merged;
          _networkFromCache = networkFromCache;
        });
      }
    } on IdsLoginException catch (e, st) {
      widget.onFetchError?.call(e, st);
      if (mounted) {
        setState(() {
          _authExpired = true;
          _error = context.l10n.campusBalance2;
        });
      }
    } on FormatException catch (e, st) {
      widget.onFetchError?.call(e, st);
      if (mounted) setState(() => _error = e.message);
    } catch (e, st) {
      widget.onFetchError?.call(e, st);
      if (mounted) {
        setState(() => _error =
            CampusBalanceCard.describeFetchError(context.l10n, e));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final data = widget.isDemoMode ? CampusBalanceCard.demoBalances : _data;
    final canRefresh = widget.isAuthenticated && !widget.isDemoMode;

    String? hint;
    if (!widget.isAuthenticated) {
      hint = context.l10n.campusBalance4;
    } else if (_error != null && data == null) {
      hint = _error;
    }

    final showRelogin = canRefresh && _authExpired && widget.onRelogin != null;

    return LiquidGlassCard(
      enabled: widget.liquidGlass,
      borderRadius: 20,
      tintColor: scheme.primaryContainer.withValues(alpha: isDark ? 0.42 : 0.46),
      accentColor: scheme.primary,
      cardColor: scheme.primaryContainer,
      cardShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _BalanceTile(
                      key: const ValueKey('balance_card_tile'),
                      icon: Icons.credit_card_rounded,
                      label: context.l10n.campusBalance5,
                      item: data?.card,
                      hint: hint,
                      loading: _loading && data == null,
                    ),
                  ),
                  VerticalDivider(
                    width: 20,
                    thickness: 1,
                    indent: 4,
                    endIndent: 4,
                    color: scheme.onPrimaryContainer.withValues(alpha: 0.15),
                  ),
                  Expanded(
                    child: _BalanceTile(
                      key: const ValueKey('balance_network_tile'),
                      icon: Icons.wifi_rounded,
                      label: context.l10n.campusBalance6,
                      item: data?.network,
                      hint: hint,
                      emptyHint: context.l10n.campusBalanceNetworkCampusOnly,
                      overrideNote: (!widget.isDemoMode && _networkFromCache)
                          ? context.l10n.campusBalanceNetworkCachedNote
                          : null,
                      loading: _loading && data == null,
                    ),
                  ),
                  if (canRefresh)
                    _loading
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : IconButton(
                            key: const ValueKey('balance_refresh_btn'),
                            tooltip: context.l10n.campusBalance7,
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              Icons.refresh_rounded,
                              color: scheme.onPrimaryContainer,
                            ),
                            onPressed: _load,
                          ),
                ],
              ),
            ),
            if (showRelogin && data == null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: TextButton.icon(
                  key: const ValueKey('balance_relogin_btn'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: widget.onRelogin,
                  icon: const Icon(Icons.login_rounded, size: 15),
                  label: Text(context.l10n.campusBalance8),
                ),
              ),
            if (_error != null && data != null)
              Padding(
                padding: const EdgeInsets.only(top: 6, right: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        showRelogin ? context.l10n.campusBalance9 : context.l10n.campusBalance10(_error ?? ""),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: scheme.error,
                            ),
                      ),
                    ),
                    if (showRelogin)
                      TextButton(
                        key: const ValueKey('balance_relogin_btn'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: widget.onRelogin,
                        child: Text(context.l10n.campusBalance11),
                      ),
                  ],
                ),
              ),
            ?widget.footer,
          ],
        ),
      ),
    );
  }
}

class _BalanceTile extends StatelessWidget {
  const _BalanceTile({
    super.key,
    required this.icon,
    required this.label,
    required this.item,
    required this.hint,
    this.emptyHint,
    this.overrideNote,
    required this.loading,
  });

  final IconData icon;
  final String label;
  final BalanceItem? item;
  final String? hint;
  final String? emptyHint;
  final String? overrideNote;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final onColor = scheme.onPrimaryContainer;
    final item = this.item;

    final Widget value;
    if (item != null) {
      value = FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '¥',
                style: textTheme.titleSmall?.copyWith(color: onColor),
              ),
              TextSpan(
                text: item.amount.toStringAsFixed(2),
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: onColor,
                ),
              ),
            ],
          ),
          maxLines: 1,
        ),
      );
    } else {
      value = Text(
        loading
            ? context.l10n.campusBalance12
            : (hint ?? emptyHint ?? context.l10n.campusBalance13),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: textTheme.bodyMedium?.copyWith(
          color: onColor.withValues(alpha: 0.8),
        ),
      );
    }

    final noteText = overrideNote ??
        (item?.note == null
            ? null
            : item!.note! == '演示数据'
                ? context.l10n.campusBalanceDemoNote
                : item.note!);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: scheme.primary),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelMedium?.copyWith(
                  color: onColor.withValues(alpha: 0.85),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        value,
        if (noteText != null)
          Text(
            noteText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelSmall?.copyWith(
              color: onColor.withValues(alpha: 0.65),
            ),
          ),
      ],
    );
  }
}
