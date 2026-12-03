import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/app_scope.dart';
import '../models/library_models.dart';
import '../services/library_opac_service.dart';
import '../widgets/liquid_glass.dart';

/// NJUST Huiwen OPAC catalog search and loan return/renewal countdown tracker.
class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  int _tabIndex = 0;
  bool _searching = false;
  bool _syncingLoans = false;
  String? _searchError;
  String? _loanMessage;
  List<LibraryBookItem> _searchResults = const [];
  List<LibraryLoanRecord> _loans = const [];

  @override
  void initState() {
    super.initState();
    _loadSavedLoans();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSavedLoans() async {
    final list = await LibraryOpacService.loadSavedLoans();
    if (mounted) {
      setState(() => _loans = list);
    }
  }

  Future<void> _searchCatalog() async {
    final kw = _searchCtrl.text.trim();
    if (kw.isEmpty) {
      setState(() => _searchError = '请输入书名、作者或关键词');
      return;
    }
    final session = AppScope.of(context).session;
    setState(() {
      _searching = true;
      _searchError = null;
    });
    try {
      final list = await LibraryOpacService(session).searchBooks(kw);
      if (!mounted) return;
      setState(() {
        _searchResults = list;
        if (list.isEmpty) {
          _searchError = '未找到匹配馆藏书目（校园网直连或开启 WebVPN 可检索完整库）';
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() => _searchError = '检索失败：$e');
      }
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _syncReaderLoans() async {
    final controller = AppScope.of(context);
    setState(() {
      _syncingLoans = true;
      _loanMessage = null;
    });
    try {
      final fetched =
          await LibraryOpacService(controller.session).fetchReaderLoans();
      final manualOnly = _loans.where((e) => e.isManual).toList();
      final merged = [...fetched, ...manualOnly];
      await LibraryOpacService.saveLoans(merged);
      await controller.syncNativeWidgetsAndReminders();
      if (!mounted) return;
      setState(() {
        _loans = merged..sort((a, b) => a.dueDate.compareTo(b.dueDate));
        _loanMessage = '已同步 ${fetched.length} 本在借图书，已自动调度到期前 3 天 / 1 天通知';
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loanMessage = e.toString().replaceFirst('FormatException: ', ''));
      }
    } finally {
      if (mounted) setState(() => _syncingLoans = false);
    }
  }

  Future<void> _addManualLoan() async {
    final titleCtrl = TextEditingController();
    final locationCtrl = TextEditingController();
    var pickedDue = DateTime.now().add(const Duration(days: 30));

    final added = await showDialog<LibraryLoanRecord>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('手动登记借阅到期提醒'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: '书名',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: locationCtrl,
                decoration: const InputDecoration(
                  labelText: '馆藏位置 / 备注（可选）',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('应还日期'),
                subtitle: Text(DateFormat('yyyy-MM-dd').format(pickedDue)),
                trailing: const Icon(Icons.calendar_today_outlined),
                onTap: () async {
                  final d = await showDatePicker(
                    context: ctx,
                    initialDate: pickedDue,
                    firstDate: DateTime.now().subtract(const Duration(days: 7)),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (d != null) {
                    setDialogState(() => pickedDue = d);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () {
                final title = titleCtrl.text.trim();
                if (title.isEmpty) return;
                Navigator.pop(
                  ctx,
                  LibraryLoanRecord(
                    id: 'manual_${DateTime.now().microsecondsSinceEpoch}',
                    title: title,
                    dueDate: pickedDue,
                    location: locationCtrl.text.trim(),
                    isManual: true,
                  ),
                );
              },
              child: const Text('添加提醒'),
            ),
          ],
        ),
      ),
    );

    titleCtrl.dispose();
    locationCtrl.dispose();
    if (added == null || !mounted) return;
    final next = [..._loans, added];
    await LibraryOpacService.saveLoans(next);
    if (!mounted) return;
    await AppScope.of(context).syncNativeWidgetsAndReminders();
    setState(() {
      _loans = next..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    });
  }

  Future<void> _deleteLoan(LibraryLoanRecord loan) async {
    final next = _loans.where((e) => e.id != loan.id).toList();
    await LibraryOpacService.saveLoans(next);
    if (!mounted) return;
    await AppScope.of(context).syncNativeWidgetsAndReminders();
    setState(() => _loans = next);
  }

  Future<void> _openUrl(Uri uri) async {
    final controller = AppScope.of(context);
    final resolved = controller.session.resolveTargetUri(uri);
    await launchUrl(resolved, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final liquidGlass = controller.settingsViewModel.settings.liquidGlass;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final now = DateTime.now();

    return Stack(
      fit: StackFit.expand,
      children: [
        if (liquidGlass) const LiquidGlassBackdrop(),
        Scaffold(
          backgroundColor: liquidGlass ? Colors.transparent : null,
          appBar: AppBar(
            flexibleSpace:
                liquidGlass ? const LiquidGlassAppBarBackground() : null,
            title: const Text('南理工图书馆 OPAC'),
            actions: [
              IconButton(
                tooltip: '打开汇文图书馆网页版',
                icon: const Icon(Icons.open_in_new_rounded),
                onPressed: () => _openUrl(LibraryOpacService.opacBaseUri),
              ),
            ],
          ),
          floatingActionButton: _tabIndex == 1
              ? FloatingActionButton.extended(
                  onPressed: _addManualLoan,
                  icon: const Icon(Icons.add_alarm_rounded),
                  label: const Text('登记到期图书'),
                )
              : null,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  const ButtonSegment(
                    value: 0,
                    label: Text('馆藏书目检索'),
                  ),
                  ButtonSegment(
                    value: 1,
                    label: Text(
                      _loans.isNotEmpty
                          ? '借阅与到期 (${_loans.length})'
                          : '借阅与到期',
                    ),
                  ),
                ],
                selected: {_tabIndex},
                onSelectionChanged: (s) => setState(() => _tabIndex = s.first),
              ),
              const SizedBox(height: 12),
              if (_tabIndex == 0) ...[
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _searchCatalog(),
                        decoration: const InputDecoration(
                          labelText: '搜索馆藏图书（支持书名 / 关键词）',
                          prefixIcon: Icon(Icons.menu_book_outlined),
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _searching ? null : _searchCatalog,
                      child: _searching
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('检索'),
                    ),
                  ],
                ),
                if (_searchError != null) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: scheme.surfaceContainerHighest,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(_searchError!),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                for (final item in _searchResults)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(
                        item.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        [
                          if (item.callNumber.isNotEmpty) '索书号 ${item.callNumber}',
                          if (item.author.isNotEmpty) item.author,
                          if (item.holdingsSummary.isNotEmpty)
                            item.holdingsSummary,
                        ].join(' · '),
                      ),
                      trailing: item.detailUrl.isNotEmpty
                          ? IconButton(
                              tooltip: '查看馆藏详情',
                              icon: const Icon(Icons.open_in_new_rounded),
                              onPressed: () =>
                                  _openUrl(Uri.parse(item.detailUrl)),
                            )
                          : null,
                    ),
                  ),
              ] else ...[
                LiquidGlassCard(
                  enabled: liquidGlass,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '借阅到期通知（自动提前 3 天与前 1 天上午 9:00 提醒）',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.tonalIcon(
                              onPressed: _syncingLoans ? null : _syncReaderLoans,
                              icon: _syncingLoans
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.sync_rounded, size: 17),
                              label: const Text('同步我的图书馆'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _openUrl(LibraryOpacService.readerHomeUri),
                              icon: const Icon(Icons.login_rounded, size: 17),
                              label: const Text('网页版续借'),
                            ),
                          ],
                        ),
                        if (_loanMessage != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _loanMessage!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.primary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (_loans.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        '暂无正在追踪的借阅图书，可点击顶部“同步我的图书馆”或右下角“登记到期图书”。',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                else
                  for (final loan in _loans) ...[
                    Builder(
                      builder: (context) {
                        final days = loan.daysRemainingAt(now);
                        final badgeColor = days <= 1
                            ? scheme.error
                            : (days <= 3 ? Colors.deepOrange : Colors.teal);
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: badgeColor.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                loan.statusLabelAt(now),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: badgeColor,
                                ),
                              ),
                            ),
                            title: Text(
                              loan.title,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              '应还日期：${DateFormat('yyyy-MM-dd').format(loan.dueDate)}'
                              '${loan.location.isNotEmpty ? ' · ${loan.location}' : ''}'
                              '${loan.renewCount > 0 ? ' · 已续借${loan.renewCount}次' : ''}',
                            ),
                            trailing: IconButton(
                              tooltip: '已还书 / 移除',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _deleteLoan(loan),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}
