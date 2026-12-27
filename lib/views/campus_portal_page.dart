import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/app_scope.dart';
import '../data/app_type_scale.dart';
import '../models/app_settings.dart';
import '../services/campus_pan_client_config.dart';
import '../services/pan_download_service.dart';
import '../services/student_affairs_service.dart';
import '../services/webvpn_service.dart';
import '../utils/open_external_link.dart';
import '../widgets/feature_search.dart';
import '../widgets/liquid_glass.dart';
import '../l10n/l10n.dart';
import '../widgets/donate_action_button.dart';
import 'campus_pan_page.dart';
import 'student_affairs_home_page.dart';

enum PortalCategory {
  academic('教务学业'),
  life('生活财务'),
  research('图书科研');

  const PortalCategory(this.label);

  final String label;
}

class _PortalEntry {
  const _PortalEntry({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.url,
    required this.category,
    required this.icon,
    this.supportsWebVpn = true,
  });

  final String id;
  final String title;
  final String subtitle;
  final String url;
  final PortalCategory category;
  final IconData icon;
  final bool supportsWebVpn;
}

List<_PortalEntry> _portalEntries(AppLocalizations l10n) => [
  _PortalEntry(
    id: 'ehall',
    title: l10n.portal5,
    subtitle: l10n.portal6,
    url: 'https://ehall.njust.edu.cn',
    category: PortalCategory.life,
    icon: Icons.hub_outlined,
  ),
  _PortalEntry(
    id: 'bkjw',
    title: l10n.portal7,
    subtitle: l10n.portal8,
    url: 'https://bkjw.njust.edu.cn',
    category: PortalCategory.academic,
    icon: Icons.school_outlined,
  ),
  _PortalEntry(
    id: 'gs',
    title: l10n.portal9,
    subtitle: l10n.portal10,
    url: 'https://gs.njust.edu.cn',
    category: PortalCategory.academic,
    icon: Icons.workspace_premium_outlined,
  ),
  _PortalEntry(
    id: 'lib',
    title: l10n.portal11,
    subtitle: l10n.portal12,
    url: 'https://lib.njust.edu.cn',
    category: PortalCategory.research,
    icon: Icons.local_library_outlined,
  ),
  _PortalEntry(
    id: 'jwc',
    title: l10n.portal13,
    subtitle: l10n.portal14,
    url: 'https://jwc.njust.edu.cn',
    category: PortalCategory.academic,
    icon: Icons.campaign_outlined,
    supportsWebVpn: false,
  ),
  _PortalEntry(
    id: 'net',
    title: l10n.portal15,
    subtitle: l10n.portal16,
    url: 'http://202.119.81.66',
    category: PortalCategory.life,
    icon: Icons.wifi_tethering_rounded,
  ),
  _PortalEntry(
    id: 'cwcx',
    title: l10n.portal17,
    subtitle: l10n.portal18,
    url: 'https://cwcx.njust.edu.cn',
    category: PortalCategory.life,
    icon: Icons.account_balance_wallet_outlined,
  ),
  _PortalEntry(
    id: 'ms',
    title: l10n.portal19,
    subtitle: l10n.portal20,
    url: 'https://ms.njust.edu.cn',
    category: PortalCategory.research,
    icon: Icons.verified_outlined,
  ),
  _PortalEntry(
    id: 'mail',
    title: l10n.portal21,
    subtitle: l10n.portal22,
    url: 'https://mail.njust.edu.cn',
    category: PortalCategory.research,
    icon: Icons.mail_outline_rounded,
    supportsWebVpn: false,
  ),
  _PortalEntry(
    id: 'xsgz',
    title: l10n.portal23,
    subtitle: l10n.portal24,
    url: 'https://xsgz.njust.edu.cn',
    category: PortalCategory.academic,
    icon: Icons.badge_outlined,
  ),
  _PortalEntry(
    id: 'xg',
    title: l10n.featureXgTitle,
    subtitle: l10n.portalXgSubtitle,
    url: '${StudentAffairsService.entryUri}',
    category: PortalCategory.academic,
    icon: Icons.groups_2_outlined,
    supportsWebVpn: false,
  ),
  _PortalEntry(
    id: 'pan',
    title: l10n.featurePanTitle,
    subtitle: l10n.portalPanSubtitle,
    url: '${PanClientConfig.siteUri}',
    category: PortalCategory.life,
    icon: Icons.cloud_outlined,
    supportsWebVpn: false,
  ),
  _PortalEntry(
    id: 'jy',
    title: l10n.portal25,
    subtitle: l10n.portal26,
    url: 'https://jy.njust.edu.cn',
    category: PortalCategory.life,
    icon: Icons.apartment_outlined,
    supportsWebVpn: false,
  ),
  _PortalEntry(
    id: 'xyy',
    title: l10n.portal27,
    subtitle: l10n.portal28,
    url: 'https://xyy.njust.edu.cn',
    category: PortalCategory.life,
    icon: Icons.local_hospital_outlined,
    supportsWebVpn: false,
  ),
];

String _portalUrl(_PortalEntry entry, {required bool useWebVpn}) {
  if (!useWebVpn || !entry.supportsWebVpn) return entry.url;
  return WebVpnService.toWebVpnUri(Uri.parse(entry.url)).toString();
}

/// Chosen by the user, or found to be needed.
bool _usesWebVpn(BuildContext context) {
  final controller = AppScope.of(context);
  return switch (controller.settingsViewModel.settings.networkMode) {
    NetworkMode.auto => controller.session.useWebVpn,
    final mode => mode == NetworkMode.webVpn,
  };
}

/// The school websites of the directory, for the search on the tools page,
/// which has entries of its own for those the app shows itself.
List<FeatureSearchEntry> portalSearchEntries(BuildContext context) {
  final l10n = context.l10n;
  final useWebVpn = _usesWebVpn(context);
  return [
    for (final entry in _portalEntries(l10n))
      if (entry.id != 'xg' && entry.id != 'pan')
        FeatureSearchEntry(
          icon: entry.icon,
          title: entry.title,
          location: '${l10n.navFeatures} › ${l10n.featurePortalTitle}',
          keywords: '${entry.subtitle} ${entry.url}',
          onTap: () => openExternalLink(
            context,
            Uri.parse(_portalUrl(entry, useWebVpn: useWebVpn)),
          ),
        ),
  ];
}

class _PhoneDirectoryEntry {
  const _PhoneDirectoryEntry({
    required this.department,
    required this.phone,
    required this.campus,
    required this.note,
    this.badge,
  });

  final String department;
  final String phone;
  final String campus;
  final String note;
  final String? badge;
}

class WebVpnConversionResult {
  const WebVpnConversionResult({
    required this.outputUrl,
    required this.isUnwrapped,
    required this.statusLabel,
  });

  final String outputUrl;
  final bool isUnwrapped;
  final String statusLabel;
}

class CampusPortalPage extends StatefulWidget {
  const CampusPortalPage({super.key});

  /// Bidirectional converter between NJUST campus URLs and `webvpn.njust.edu.cn` links.
  @visibleForTesting
  static WebVpnConversionResult? convertCampusUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    var normalized = trimmed;
    if (!RegExp(r'^https?://', caseSensitive: false).hasMatch(normalized)) {
      final isIp = RegExp(r'^\d{1,3}(?:\.\d{1,3}){3}(?:[:/]|$)').hasMatch(normalized);
      normalized = isIp ? 'http://$normalized' : 'https://$normalized';
    }

    final uri = Uri.tryParse(normalized);
    if (uri == null || uri.host.isEmpty) {
      return null;
    }

    if (WebVpnService.isWebVpnUri(uri)) {
      final unwrapped = WebVpnService.tryFromWebVpnUri(uri);
      if (unwrapped == null) return null;
      return WebVpnConversionResult(
        outputUrl: unwrapped.toString(),
        isUnwrapped: true,
        statusLabel: appL10n.portal3,
      );
    }

    final wrapped = WebVpnService.toWebVpnUri(uri);
    return WebVpnConversionResult(
      outputUrl: wrapped.toString(),
      isUnwrapped: false,
      statusLabel: appL10n.portal4,
    );
  }

  @override
  State<CampusPortalPage> createState() => _CampusPortalPageState();
}

class _CampusPortalPageState extends State<CampusPortalPage> {
  static const String _prefFavoritesKey = 'jjyy_portal_favorites_v1';

  List<_PortalEntry> get _portals => _portalEntries(context.l10n);

  List<_PhoneDirectoryEntry> get _phones => [
    _PhoneDirectoryEntry(
      department: context.l10n.portal29,
      phone: '025-84315110',
      campus: '南京校区',
      note: context.l10n.portal31,
      badge: '24h紧急',
    ),
    _PhoneDirectoryEntry(
      department: context.l10n.portal33,
      phone: '025-84315733',
      campus: '南京校区',
      note: context.l10n.portal35,
      badge: '急诊',
    ),
    _PhoneDirectoryEntry(
      department: context.l10n.portal37,
      phone: '025-84432121',
      campus: '南京校区',
      note: context.l10n.portal39,
    ),
    _PhoneDirectoryEntry(
      department: context.l10n.portal40,
      phone: '025-84315205',
      campus: '南京校区',
      note: context.l10n.portal42,
    ),
    _PhoneDirectoryEntry(
      department: context.l10n.portal43,
      phone: '025-84315264',
      campus: '南京校区',
      note: context.l10n.portal45,
    ),
    _PhoneDirectoryEntry(
      department: context.l10n.portal46,
      phone: '025-84315902',
      campus: '南京校区',
      note: context.l10n.portal48,
    ),
    _PhoneDirectoryEntry(
      department: context.l10n.portal49,
      phone: '025-84314962',
      campus: '南京校区',
      note: context.l10n.portal51,
    ),
    _PhoneDirectoryEntry(
      department: context.l10n.portal52,
      phone: '025-84315892',
      campus: '南京校区',
      note: context.l10n.portal54,
    ),
    _PhoneDirectoryEntry(
      department: context.l10n.portal55,
      phone: '025-84315650',
      campus: '南京校区',
      note: context.l10n.portal57,
    ),
    _PhoneDirectoryEntry(
      department: context.l10n.portal58,
      phone: '025-84315200',
      campus: '南京校区',
      note: context.l10n.portal60,
    ),
    _PhoneDirectoryEntry(
      department: context.l10n.portal61,
      phone: '025-84315069',
      campus: '南京校区',
      note: context.l10n.portal63,
    ),
    _PhoneDirectoryEntry(
      department: context.l10n.portal64,
      phone: '025-84315730',
      campus: '南京校区',
      note: context.l10n.portal66,
    ),
    _PhoneDirectoryEntry(
      department: context.l10n.portal67,
      phone: '025-84315053',
      campus: '南京校区',
      note: context.l10n.portal69,
    ),
    _PhoneDirectoryEntry(
      department: context.l10n.portal70,
      phone: '025-84315114',
      campus: '南京校区',
      note: context.l10n.portal72,
    ),
    _PhoneDirectoryEntry(
      department: context.l10n.portal73,
      phone: '0510-82185233',
      campus: '江阴校区',
      note: context.l10n.portal75,
      badge: '江阴',
    ),
    _PhoneDirectoryEntry(
      department: context.l10n.portal77,
      phone: '0510-82188218',
      campus: '江阴校区',
      note: context.l10n.portal79,
    ),
    _PhoneDirectoryEntry(
      department: context.l10n.portal80,
      phone: '025-84315771',
      campus: '江阴校区',
      note: context.l10n.portal82,
    ),
  ];

  final TextEditingController _urlCtrl = TextEditingController();
  final TextEditingController _phoneSearchCtrl = TextEditingController();

  bool _initialized = false;
  int _segment = 0;
  bool _useWebVpnMode = false;
  bool _onlyFavorites = false;
  PortalCategory? _selectedCategory;
  Set<String> _favorites = {};

  String _phoneQuery = '';
  String _campusFilter = '全部';

  String _campusLabel(String campus) => switch (campus) {
        '全部' => context.l10n.portalCampusAll,
        '南京校区' => context.l10n.portalNanjing,
        '江阴校区' => context.l10n.portalJiangyin,
        _ => campus,
      };

  String _badgeLabel(String badge) => switch (badge) {
        '24h紧急' => context.l10n.portalBadge24h,
        '急诊' => context.l10n.portalBadgeEr,
        '江阴' => context.l10n.portalBadgeJiangyin,
        _ => badge,
      };

  String _categoryLabel(PortalCategory category) => switch (category) {
        PortalCategory.academic => context.l10n.portalCatAcademic,
        PortalCategory.life => context.l10n.portalCatLife,
        PortalCategory.research => context.l10n.portalCatResearch,
      };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _useWebVpnMode = _usesWebVpn(context);
    _loadFavorites();
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _phoneSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_prefFavoritesKey) ?? const [];
      if (!mounted) return;
      setState(() => _favorites = list.toSet());
    } catch (_) {}
  }

  Future<void> _toggleFavorite(String id) async {
    final next = Set<String>.from(_favorites);
    if (!next.add(id)) {
      next.remove(id);
    }
    setState(() => _favorites = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefFavoritesKey, next.toList());
    } catch (_) {}
  }

  String _effectivePortalUrl(_PortalEntry entry) {
    return _portalUrl(entry, useWebVpn: _useWebVpnMode);
  }

  Future<void> _copyText(String value, {String? label}) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.portal85(label ?? context.l10n.portalLinkLabel, value))));
  }

  /// Systems with a page of their own in the app open there.
  void _openPortal(_PortalEntry entry) {
    final page = PanDownloadService.isSupported
        ? switch (entry.id) {
            'xg' => const StudentAffairsHomePage(),
            'pan' => const CampusPanPage(),
            _ => null,
          }
        : null;
    if (page == null) {
      _launchExternal(_effectivePortalUrl(entry));
      return;
    }
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
  }

  Future<void> _launchExternal(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return;
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.portal86(rawUrl))),
        );
        await Clipboard.setData(ClipboardData(text: rawUrl));
      }
    } catch (_) {
      if (!mounted) return;
      await Clipboard.setData(ClipboardData(text: rawUrl));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.portal87(rawUrl))),
      );
    }
  }

  List<_PortalEntry> get _filteredPortals {
    final filtered = _portals.where((p) {
      if (_onlyFavorites && !_favorites.contains(p.id)) return false;
      if (_selectedCategory != null && p.category != _selectedCategory) {
        return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      final fa = _favorites.contains(a.id) ? 0 : 1;
      final fb = _favorites.contains(b.id) ? 0 : 1;
      return fa.compareTo(fb);
    });
    return filtered;
  }

  List<_PhoneDirectoryEntry> get _filteredPhones {
    final q = _phoneQuery.trim().toLowerCase();
    return _phones.where((p) {
      if (_campusFilter != '全部' && p.campus != _campusFilter) return false;
      if (q.isEmpty) return true;
      return p.department.toLowerCase().contains(q) ||
          p.phone.toLowerCase().contains(q) ||
          p.note.toLowerCase().contains(q) ||
          p.campus.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final settingsVm = controller.settingsViewModel;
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
                title: Text(context.l10n.portal89),
                actions: const [DonateActionButton()],
              ),
              body: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(16, 6, 16, 8),
                    child: SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<int>(
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment<int>(
                            value: 0,
                            icon: Icon(Icons.vpn_lock_outlined, size: 18),
                            label: Text(context.l10n.portal90),
                          ),
                          ButtonSegment<int>(
                            value: 1,
                            icon: Icon(Icons.contact_phone_outlined, size: 18),
                            label: Text(context.l10n.portal91),
                          ),
                        ],
                        selected: {_segment},
                        onSelectionChanged: (sel) =>
                            setState(() => _segment = sel.first),
                      ),
                    ),
                  ),
                  Expanded(
                    child: _segment == 0
                        ? _buildPortalsBody(context, liquidGlass, scheme)
                        : _buildPhoneDirectoryBody(context, liquidGlass, scheme),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPortalsBody(
    BuildContext context,
    bool liquidGlass,
    ColorScheme scheme,
  ) {
    final conversion = CampusPortalPage.convertCampusUrl(_urlCtrl.text);
    final portals = _filteredPortals;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        // Bidirectional WebVPN URL Converter Card.
        LiquidGlassCard(
          enabled: liquidGlass,
          borderRadius: 18,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.swap_horiz_rounded, color: scheme.primary, size: 20),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      context.l10n.portal92,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('portal_webvpn_input'),
                controller: _urlCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: context.l10n.portal93,
                  prefixIcon: const Icon(Icons.link_rounded, size: 19),
                  suffixIcon: _urlCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _urlCtrl.clear();
                            setState(() {});
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              if (conversion != null) ...[
                const SizedBox(height: 10),
                Text(
                  conversion.statusLabel,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: SelectableText(
                    conversion.outputUrl,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontFamily: 'monospace',
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const ValueKey('portal_webvpn_copy_btn'),
                        onPressed: () =>
                            _copyText(conversion.outputUrl, label: context.l10n.portal94),
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        label: Text(context.l10n.portal95),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        key: const ValueKey('portal_webvpn_open_btn'),
                        onPressed: () => _launchExternal(conversion.outputUrl),
                        icon: const Icon(Icons.open_in_new_rounded, size: 16),
                        label: Text(context.l10n.portal96),
                      ),
                    ),
                  ],
                ),
              ] else if (_urlCtrl.text.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  context.l10n.portal97,
                  style: TextStyle(fontSize: 12, color: scheme.error),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),

        // WebVPN mode switch & category chips.
        LiquidGlassCard(
          enabled: liquidGlass,
          borderRadius: 16,
          padding: const EdgeInsets.fromLTRB(14, 6, 8, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.portal98,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          _useWebVpnMode
                              ? context.l10n.portal99
                              : context.l10n.portal100,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    key: const ValueKey('portal_webvpn_mode_switch'),
                    value: _useWebVpnMode,
                    onChanged: (v) => setState(() => _useWebVpnMode = v),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 34,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    FilterChip(
                      label: Text(context.l10n.portal101),
                      selected: !_onlyFavorites && _selectedCategory == null,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => setState(() {
                        _onlyFavorites = false;
                        _selectedCategory = null;
                      }),
                    ),
                    const SizedBox(width: 6),
                    FilterChip(
                      label: Text(context.l10n.portal102(_favorites.length)),
                      selected: _onlyFavorites,
                      visualDensity: VisualDensity.compact,
                      onSelected: (v) => setState(() {
                        _onlyFavorites = v;
                        if (v) _selectedCategory = null;
                      }),
                    ),
                    for (final cat in PortalCategory.values) ...[
                      const SizedBox(width: 6),
                      FilterChip(
                        label: Text(_categoryLabel(cat)),
                        selected: !_onlyFavorites && _selectedCategory == cat,
                        visualDensity: VisualDensity.compact,
                        onSelected: (v) => setState(() {
                          _onlyFavorites = false;
                          _selectedCategory = v ? cat : null;
                        }),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // Official NJUST Portals list.
        if (portals.isEmpty)
          LiquidGlassCard(
            enabled: liquidGlass,
            padding: const EdgeInsets.all(24),
            child: Center(child: Text(context.l10n.portal103)),
          )
        else
          for (final entry in portals)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: LiquidGlassCard(
                enabled: liquidGlass,
                borderRadius: 16,
                margin: EdgeInsets.zero,
                child: ListTile(
                  contentPadding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
                  leading: CircleAvatar(
                    radius: 19,
                    backgroundColor: scheme.primary.withValues(alpha: 0.12),
                    foregroundColor: scheme.primary,
                    child: Icon(entry.icon, size: 20),
                  ),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          entry.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (_useWebVpnMode && entry.supportsWebVpn) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            'VPN',
                            style: TextStyle(
                              fontSize: AppTypeScale.micro,
                              fontWeight: FontWeight.w700,
                              color: scheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  subtitle: Text(
                    entry.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: context.l10n.portal104,
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          _favorites.contains(entry.id)
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: _favorites.contains(entry.id)
                              ? Colors.amber.shade600
                              : scheme.outline,
                          size: 20,
                        ),
                        onPressed: () => _toggleFavorite(entry.id),
                      ),
                      IconButton(
                        tooltip: context.l10n.portal105,
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        onPressed: () => _copyText(
                          _effectivePortalUrl(entry),
                          label: entry.title,
                        ),
                      ),
                    ],
                  ),
                  onTap: () => _openPortal(entry),
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildPhoneDirectoryBody(
    BuildContext context,
    bool liquidGlass,
    ColorScheme scheme,
  ) {
    final phones = _filteredPhones;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        TextField(
          key: const ValueKey('portal_phone_search'),
          controller: _phoneSearchCtrl,
          onChanged: (val) => setState(() => _phoneQuery = val),
          decoration: InputDecoration(
            isDense: true,
            hintText: context.l10n.portal106,
            prefixIcon: const Icon(Icons.search, size: 19),
            suffixIcon: _phoneQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    onPressed: () {
                      _phoneSearchCtrl.clear();
                      setState(() => _phoneQuery = '');
                    },
                  )
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 34,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final campus in const ['全部', '南京校区', '江阴校区']) ...[
                FilterChip(
                  label: Text(_campusLabel(campus)),
                  selected: _campusFilter == campus,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => setState(() => _campusFilter = campus),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (phones.isEmpty)
          LiquidGlassCard(
            enabled: liquidGlass,
            padding: const EdgeInsets.all(24),
            child: Center(child: Text(context.l10n.portal110)),
          )
        else
          for (final item in phones)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: LiquidGlassCard(
                enabled: liquidGlass,
                borderRadius: 16,
                margin: EdgeInsets.zero,
                child: ListTile(
                  contentPadding: const EdgeInsets.fromLTRB(14, 4, 8, 4),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          item.department,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (item.badge != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: item.badge == '24h紧急' || item.badge == '急诊'
                                ? scheme.errorContainer
                                : scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _badgeLabel(item.badge!),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: item.badge == '24h紧急' ||
                                      item.badge == '急诊'
                                  ? scheme.onErrorContainer
                                  : scheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 2),
                      Text(
                        '${item.phone} · ${_campusLabel(item.campus)}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: scheme.primary,
                        ),
                      ),
                      Text(
                        item.note,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: context.l10n.portal115,
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        onPressed: () =>
                            _copyText(item.phone, label: item.department),
                      ),
                      IconButton(
                        tooltip: context.l10n.portal116,
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          Icons.call_rounded,
                          size: 19,
                          color: scheme.primary,
                        ),
                        onPressed: () => _launchExternal('tel:${item.phone}'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
