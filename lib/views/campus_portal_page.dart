import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/app_scope.dart';
import '../data/app_type_scale.dart';
import '../services/webvpn_service.dart';
import '../widgets/liquid_glass.dart';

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
        statusLabel: '已从 WebVPN 还原校内原址',
      );
    }

    final wrapped = WebVpnService.toWebVpnUri(uri);
    return WebVpnConversionResult(
      outputUrl: wrapped.toString(),
      isUnwrapped: false,
      statusLabel: '已生成校外免客户端 WebVPN 链接',
    );
  }

  @override
  State<CampusPortalPage> createState() => _CampusPortalPageState();
}

class _CampusPortalPageState extends State<CampusPortalPage> {
  static const String _prefFavoritesKey = 'jjyy_portal_favorites_v1';

  static const List<_PortalEntry> _portals = [
    _PortalEntry(
      id: 'ehall',
      title: '智慧理工服务大厅',
      subtitle: '请假、成绩证明、失物招领与综合办事',
      url: 'https://ehall.njust.edu.cn',
      category: PortalCategory.life,
      icon: Icons.hub_outlined,
    ),
    _PortalEntry(
      id: 'bkjw',
      title: '本科生教务系统',
      subtitle: '强智教务选课、成绩、培养方案与评教',
      url: 'https://bkjw.njust.edu.cn',
      category: PortalCategory.academic,
      icon: Icons.school_outlined,
    ),
    _PortalEntry(
      id: 'gs',
      title: '研究生教育系统',
      subtitle: '研究生培养计划、选课与成绩管理',
      url: 'https://gs.njust.edu.cn',
      category: PortalCategory.academic,
      icon: Icons.workspace_premium_outlined,
    ),
    _PortalEntry(
      id: 'lib',
      title: '图书馆馆藏检索',
      subtitle: '馆藏书目、电子资源与座位预约入口',
      url: 'https://lib.njust.edu.cn',
      category: PortalCategory.research,
      icon: Icons.local_library_outlined,
    ),
    _PortalEntry(
      id: 'jwc',
      title: '教务处通知官网',
      subtitle: '选课通知、重修安排与考试教务公告',
      url: 'https://jwc.njust.edu.cn',
      category: PortalCategory.academic,
      icon: Icons.campaign_outlined,
      supportsWebVpn: false,
    ),
    _PortalEntry(
      id: 'net',
      title: '校园网自助计费',
      subtitle: '套餐办理、设备下线与校园网账号管理',
      url: 'http://202.119.81.66',
      category: PortalCategory.life,
      icon: Icons.wifi_tethering_rounded,
    ),
    _PortalEntry(
      id: 'cwcx',
      title: '财务综合缴费平台',
      subtitle: '学费、住宿费缴纳与科研报销查询',
      url: 'https://cwcx.njust.edu.cn',
      category: PortalCategory.life,
      icon: Icons.account_balance_wallet_outlined,
    ),
    _PortalEntry(
      id: 'ms',
      title: '正版软件管理中心',
      subtitle: '校园正版 Office / MATLAB / WPS 激活',
      url: 'https://ms.njust.edu.cn',
      category: PortalCategory.research,
      icon: Icons.verified_outlined,
    ),
    _PortalEntry(
      id: 'mail',
      title: '南理工官方邮箱',
      subtitle: '@njust.edu.cn 校内师生电子邮箱',
      url: 'https://mail.njust.edu.cn',
      category: PortalCategory.research,
      icon: Icons.mail_outline_rounded,
      supportsWebVpn: false,
    ),
    _PortalEntry(
      id: 'xsgz',
      title: '奥蓝学生管理',
      subtitle: '综合测评、资助评优与学工系统',
      url: 'https://xsgz.njust.edu.cn',
      category: PortalCategory.academic,
      icon: Icons.badge_outlined,
    ),
    _PortalEntry(
      id: 'jy',
      title: '江阴校区官网',
      subtitle: '江阴临港校区新闻公告与校园信息',
      url: 'https://jy.njust.edu.cn',
      category: PortalCategory.life,
      icon: Icons.apartment_outlined,
      supportsWebVpn: false,
    ),
    _PortalEntry(
      id: 'xyy',
      title: '校医院健康服务',
      subtitle: '就医指引、体检通知与公费医疗说明',
      url: 'https://xyy.njust.edu.cn',
      category: PortalCategory.life,
      icon: Icons.local_hospital_outlined,
      supportsWebVpn: false,
    ),
  ];

  static const List<_PhoneDirectoryEntry> _phones = [
    _PhoneDirectoryEntry(
      department: '保卫处 24小时校园报警',
      phone: '025-84315110',
      campus: '南京校区',
      note: '校园治安求助、突发事件处置与交通协助',
      badge: '24h紧急',
    ),
    _PhoneDirectoryEntry(
      department: '校医院急诊室',
      phone: '025-84315733',
      campus: '南京校区',
      note: '夜间急诊与突发伤病处理',
      badge: '急诊',
    ),
    _PhoneDirectoryEntry(
      department: '校医院总值班 / 门诊',
      phone: '025-84432121',
      campus: '南京校区',
      note: '日常门诊咨询与转诊流程咨询',
    ),
    _PhoneDirectoryEntry(
      department: '学校总值班室',
      phone: '025-84315205',
      campus: '南京校区',
      note: '校级应急值班与综合协调',
    ),
    _PhoneDirectoryEntry(
      department: '教务处综合咨询',
      phone: '025-84315264',
      campus: '南京校区',
      note: '选课、成绩单、学籍与考试安排咨询',
    ),
    _PhoneDirectoryEntry(
      department: '图书馆总服务台 / 办公室',
      phone: '025-84315902',
      campus: '南京校区',
      note: '开闭馆时间、借阅权限与馆藏事务',
    ),
    _PhoneDirectoryEntry(
      department: '图书馆信息咨询',
      phone: '025-84314962',
      campus: '南京校区',
      note: '数据库使用、查收查引与文献传递',
    ),
    _PhoneDirectoryEntry(
      department: '心理健康教育中心预约',
      phone: '025-84315892',
      campus: '南京校区',
      note: '心理咨询预约与心理健康支持',
    ),
    _PhoneDirectoryEntry(
      department: '校园网充值与故障报修',
      phone: '025-84315650',
      campus: '南京校区',
      note: '寝室网口故障、认证账号异常排查',
    ),
    _PhoneDirectoryEntry(
      department: '校园一卡通服务',
      phone: '025-84315200',
      campus: '南京校区',
      note: '实体卡补办、门禁权限与圈存异常',
    ),
    _PhoneDirectoryEntry(
      department: '智慧理工综合服务咨询',
      phone: '025-84315069',
      campus: '南京校区',
      note: '统一身份认证、VPN 及线上流程协助',
    ),
    _PhoneDirectoryEntry(
      department: '后勤水电故障报修',
      phone: '025-84315730',
      campus: '南京校区',
      note: '宿舍供水、电路跳闸及设施维修',
    ),
    _PhoneDirectoryEntry(
      department: '后勤水电收费查询',
      phone: '025-84315053',
      campus: '南京校区',
      note: '宿舍电费补贴与水电账单咨询',
    ),
    _PhoneDirectoryEntry(
      department: '南京校区查号台',
      phone: '025-84315114',
      campus: '南京校区',
      note: '校内其他部门与学院办公号码转查',
    ),
    _PhoneDirectoryEntry(
      department: '江阴校区师生服务大厅',
      phone: '0510-82185233',
      campus: '江阴校区',
      note: '江阴临港校区一站式综合事务办理',
      badge: '江阴',
    ),
    _PhoneDirectoryEntry(
      department: '江阴校区总值班 / 后勤事务办',
      phone: '0510-82188218',
      campus: '江阴校区',
      note: '江阴校区总机、值班与后勤保修协调',
    ),
    _PhoneDirectoryEntry(
      department: '江阴校区教学教务办',
      phone: '025-84315771',
      campus: '江阴校区',
      note: '江阴学院排课、考试与教学运行咨询',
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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final settings = AppScope.of(context).settingsViewModel.settings;
    _useWebVpnMode = settings.useWebVpn;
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
    if (!_useWebVpnMode || !entry.supportsWebVpn) return entry.url;
    return WebVpnService.toWebVpnUri(Uri.parse(entry.url)).toString();
  }

  Future<void> _copyText(String value, {String label = '链接'}) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('已复制$label：$value')));
  }

  Future<void> _launchExternal(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return;
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('未能唤起系统应用打开，已复制：$rawUrl')),
        );
        await Clipboard.setData(ClipboardData(text: rawUrl));
      }
    } catch (_) {
      if (!mounted) return;
      await Clipboard.setData(ClipboardData(text: rawUrl));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('当前环境无法直接打开，已复制：$rawUrl')),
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
                title: const Text('服务导航黄页'),
              ),
              body: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                    child: SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<int>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment<int>(
                            value: 0,
                            icon: Icon(Icons.vpn_lock_outlined, size: 18),
                            label: Text('系统直达 & WebVPN'),
                          ),
                          ButtonSegment<int>(
                            value: 1,
                            icon: Icon(Icons.contact_phone_outlined, size: 18),
                            label: Text('双校区电话黄页'),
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
                  Text(
                    '校内网址 ↔ WebVPN 双向转换器',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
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
                  hintText: '输入校内域名或IP（如 bkjw.njust.edu.cn / 202.119.81.66）',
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
                            _copyText(conversion.outputUrl, label: '转换后网址'),
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        label: const Text('复制链接'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        key: const ValueKey('portal_webvpn_open_btn'),
                        onPressed: () => _launchExternal(conversion.outputUrl),
                        icon: const Icon(Icons.open_in_new_rounded, size: 16),
                        label: const Text('浏览器打开'),
                      ),
                    ),
                  ],
                ),
              ] else if (_urlCtrl.text.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  '请输入有效域名或 IPv4 地址',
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
                        const Text(
                          '校外 WebVPN 直连模式',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          _useWebVpnMode
                              ? '打开内网系统时自动转为 webvpn.njust.edu.cn'
                              : '校园网直连原地址（校外可随时开启）',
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
                      label: const Text('全部'),
                      selected: !_onlyFavorites && _selectedCategory == null,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => setState(() {
                        _onlyFavorites = false;
                        _selectedCategory = null;
                      }),
                    ),
                    const SizedBox(width: 6),
                    FilterChip(
                      label: Text('收藏 (${_favorites.length})'),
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
                        label: Text(cat.label),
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
            child: const Center(child: Text('暂无匹配的常用服务入口')),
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
                        tooltip: '收藏',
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
                        tooltip: '复制地址',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        onPressed: () => _copyText(
                          _effectivePortalUrl(entry),
                          label: entry.title,
                        ),
                      ),
                    ],
                  ),
                  onTap: () => _launchExternal(_effectivePortalUrl(entry)),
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
            hintText: '搜索部门、急诊、保卫、水电、网络…',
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
                  label: Text(campus),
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
            child: const Center(child: Text('未找到匹配的校内电话条目')),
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
                            item.badge!,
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
                        '${item.phone} · ${item.campus}',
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
                        tooltip: '复制号码',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        onPressed: () =>
                            _copyText(item.phone, label: item.department),
                      ),
                      IconButton(
                        tooltip: '拨打电话',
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
