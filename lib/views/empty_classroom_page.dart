import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../data/schedule_time_format.dart';
import '../models/classroom_availability.dart';
import '../services/njust_jwc_service.dart';
import '../services/njust_session.dart';
import '../widgets/liquid_glass.dart';
import 'login_page.dart';

class EmptyClassroomPage extends StatefulWidget {
  const EmptyClassroomPage({super.key});

  @override
  State<EmptyClassroomPage> createState() => _EmptyClassroomPageState();
}

class _EmptyClassroomPageState extends State<EmptyClassroomPage> {
  static const List<String> _weekdays = [
    '周一',
    '周二',
    '周三',
    '周四',
    '周五',
    '周六',
    '周日',
  ];

  final _keywordCtrl = TextEditingController();

  List<CampusOption> _campuses = ClassroomQueryMeta.defaultCampuses;
  List<BuildingOption> _buildings = const [];
  String _selectedSemester = '';
  String _selectedCampusId = ClassroomQueryMeta.defaultCampuses.first.id;
  String _selectedBuildingId = '';
  int _selectedWeek = 1;
  int _selectedWeekday = 1;
  int _periodFilterIndex = -1; // -1 = 全天都有空, 0..4 = 对应大节
  bool _onlyFree = true;

  bool _loadingMeta = false;
  bool _loadingRooms = false;
  bool _needsLogin = false;
  String? _errorMessage;
  List<ClassroomStatus>? _rooms;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final controller = AppScope.of(context);
    final s = controller.settingsViewModel.settings;
    final now = ScheduleTimeFormat.nowBeijing();
    final effectiveStart = controller.scheduleViewModel.schedule
        .effectiveSemesterStart(overrideStart: s.semesterStartDate);
    _selectedWeek = controller.scheduleViewModel.schedule
        .currentWeekForDate(
          now,
          overrideStart: effectiveStart,
          maxWeeks: s.totalWeeks,
        )
        .clamp(1, s.totalWeeks);
    _selectedWeekday = now.weekday.clamp(1, 7);
    _selectedSemester = controller.scheduleViewModel.schedule.semester;

    if (controller.loginViewModel.hasSessionCookies) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadMetaAndBuildings();
      });
    } else {
      _needsLogin = true;
    }
  }

  @override
  void dispose() {
    _keywordCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMetaAndBuildings() async {
    final controller = AppScope.of(context);
    if (!controller.loginViewModel.hasSessionCookies) {
      setState(() => _needsLogin = true);
      return;
    }
    setState(() {
      _loadingMeta = true;
      _needsLogin = false;
      _errorMessage = null;
    });

    try {
      final jwc = NjustJwcService(controller.session);
      final meta = await jwc.fetchClassroomQueryMeta();
      if (!mounted) return;
      final campuses = meta.campuses;
      final campusId = campuses.any((c) => c.id == _selectedCampusId)
          ? _selectedCampusId
          : campuses.first.id;
      final buildings = await jwc.fetchBuildingsForCampus(campusId);
      if (!mounted) return;
      setState(() {
        _campuses = campuses;
        _selectedCampusId = campusId;
        _buildings = buildings;
        _selectedBuildingId = '';
        if (meta.selectedSemester.isNotEmpty) {
          _selectedSemester = meta.selectedSemester;
        }
        _loadingMeta = false;
      });
      await _queryClassrooms();
    } on IdsLoginException catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingMeta = false;
        _needsLogin = true;
        _errorMessage = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingMeta = false;
        _errorMessage = '加载校区与教学楼信息失败: $e';
      });
    }
  }

  Future<void> _onCampusChanged(String campusId) async {
    if (campusId == _selectedCampusId && _buildings.isNotEmpty) return;
    setState(() {
      _selectedCampusId = campusId;
      _selectedBuildingId = '';
      _buildings = const [];
      _loadingMeta = true;
      _errorMessage = null;
    });
    try {
      final jwc = NjustJwcService(AppScope.of(context).session);
      final buildings = await jwc.fetchBuildingsForCampus(campusId);
      if (!mounted) return;
      setState(() {
        _buildings = buildings;
        _loadingMeta = false;
      });
      if (!_needsLogin) {
        await _queryClassrooms();
      }
    } on IdsLoginException catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingMeta = false;
        _needsLogin = true;
        _errorMessage = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingMeta = false;
        _errorMessage = '切换校区获取教学楼失败: $e';
      });
    }
  }

  Future<void> _queryClassrooms() async {
    final controller = AppScope.of(context);
    if (!controller.loginViewModel.hasSessionCookies) {
      setState(() => _needsLogin = true);
      return;
    }
    setState(() {
      _loadingRooms = true;
      _needsLogin = false;
      _errorMessage = null;
    });
    try {
      final jwc = NjustJwcService(controller.session);
      final rooms = await jwc.fetchClassroomOccupancy(
        semester: _selectedSemester,
        campusId: _selectedCampusId,
        buildingId: _selectedBuildingId,
        week: _selectedWeek,
        weekday: _selectedWeekday,
      );
      if (!mounted) return;
      setState(() {
        _rooms = rooms;
        _loadingRooms = false;
      });
    } on IdsLoginException catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingRooms = false;
        _needsLogin = true;
        _errorMessage = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingRooms = false;
        _errorMessage = '查询空教室失败: $e';
      });
    }
  }

  Future<void> _openLogin() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const LoginPage()),
    );
    if (mounted && AppScope.of(context).loginViewModel.hasSessionCookies) {
      await _loadMetaAndBuildings();
    }
  }

  List<ClassroomStatus> _filteredRooms() {
    final source = _rooms ?? const <ClassroomStatus>[];
    final kw = _keywordCtrl.text.trim().toLowerCase();
    return source.where((room) {
      if (kw.isNotEmpty && !room.name.toLowerCase().contains(kw)) {
        return false;
      }
      if (!_onlyFree) return true;
      if (_periodFilterIndex >= 0 &&
          _periodFilterIndex < ClassroomStatus.bigSectionDefs.length) {
        final def = ClassroomStatus.bigSectionDefs[_periodFilterIndex];
        return room.isFreeForRange(def.start, def.end);
      }
      return room.slots.any((s) => s.isFree);
    }).toList();
  }

  bool _isRoomFreeInSelectedPeriod(ClassroomStatus room) {
    if (_periodFilterIndex >= 0 &&
        _periodFilterIndex < ClassroomStatus.bigSectionDefs.length) {
      final def = ClassroomStatus.bigSectionDefs[_periodFilterIndex];
      return room.isFreeForRange(def.start, def.end);
    }
    return room.slots.every((s) => s.isFree);
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final settingsVm = controller.settingsViewModel;
    final scheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: settingsVm,
      builder: (context, _) {
        final s = settingsVm.settings;
        final liquidGlass = s.liquidGlass;
        final totalWeeks = s.totalWeeks;
        final filtered = _filteredRooms();

        return Stack(
          fit: StackFit.expand,
          children: [
            if (liquidGlass) const LiquidGlassBackdrop(),
            Scaffold(
              backgroundColor: liquidGlass ? Colors.transparent : null,
              appBar: AppBar(
                flexibleSpace:
                    liquidGlass ? const LiquidGlassAppBarBackground() : null,
                title: const Text('空教室查询'),
                actions: [
                  IconButton(
                    tooltip: '刷新教室列表',
                    icon: const Icon(Icons.refresh_rounded),
                    onPressed: (_loadingMeta || _loadingRooms)
                        ? null
                        : () {
                            if (_buildings.isEmpty) {
                              _loadMetaAndBuildings();
                            } else {
                              _queryClassrooms();
                            }
                          },
                  ),
                ],
              ),
              body: ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                children: [
                  LiquidGlassCard(
                    enabled: liquidGlass,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              '校区',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                children: [
                                  for (final campus in _campuses)
                                    ChoiceChip(
                                      label: Text(campus.name),
                                      selected: campus.id == _selectedCampusId,
                                      onSelected: (_) =>
                                          _onCampusChanged(campus.id),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: DropdownButtonFormField<String>(
                                initialValue: _buildings.any(
                                  (b) => b.id == _selectedBuildingId,
                                )
                                    ? _selectedBuildingId
                                    : '',
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  isDense: true,
                                  labelText: '教学楼',
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                ),
                                items: [
                                  const DropdownMenuItem<String>(
                                    value: '',
                                    child: Text('全部教学楼'),
                                  ),
                                  for (final b in _buildings)
                                    DropdownMenuItem<String>(
                                      value: b.id,
                                      child: Text(
                                        b.name,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                                onChanged: (val) {
                                  if (val == null) return;
                                  setState(() => _selectedBuildingId = val);
                                  if (!_needsLogin) _queryClassrooms();
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: DropdownButtonFormField<int>(
                                initialValue: _selectedWeek.clamp(1, totalWeeks),
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  isDense: true,
                                  labelText: '周次',
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                ),
                                items: [
                                  for (var w = 1; w <= totalWeeks; w++)
                                    DropdownMenuItem<int>(
                                      value: w,
                                      child: Text('第$w周'),
                                    ),
                                ],
                                onChanged: (w) {
                                  if (w == null) return;
                                  setState(() => _selectedWeek = w);
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: DropdownButtonFormField<int>(
                                initialValue: _selectedWeekday,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  isDense: true,
                                  labelText: '星期',
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                ),
                                items: [
                                  for (var d = 1; d <= 7; d++)
                                    DropdownMenuItem<int>(
                                      value: d,
                                      child: Text(_weekdays[d - 1]),
                                    ),
                                ],
                                onChanged: (d) {
                                  if (d == null) return;
                                  setState(() => _selectedWeekday = d);
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              FilterChip(
                                label: const Text('有空闲时段'),
                                selected: _periodFilterIndex == -1,
                                onSelected: (_) =>
                                    setState(() => _periodFilterIndex = -1),
                              ),
                              for (var i = 0;
                                  i < ClassroomStatus.bigSectionDefs.length;
                                  i++) ...[
                                const SizedBox(width: 6),
                                FilterChip(
                                  label: Text(
                                    ClassroomStatus.bigSectionDefs[i].label,
                                  ),
                                  selected: _periodFilterIndex == i,
                                  onSelected: (_) =>
                                      setState(() => _periodFilterIndex = i),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _keywordCtrl,
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  isDense: true,
                                  hintText: '筛选教室号（如 A301 / 格物）',
                                  prefixIcon: const Icon(Icons.search, size: 19),
                                  suffixIcon: _keywordCtrl.text.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(
                                            Icons.clear,
                                            size: 18,
                                          ),
                                          onPressed: () {
                                            _keywordCtrl.clear();
                                            setState(() {});
                                          },
                                        )
                                      : null,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.icon(
                              onPressed: (_loadingMeta || _loadingRooms)
                                  ? null
                                  : _queryClassrooms,
                              icon: const Icon(Icons.search_rounded, size: 18),
                              label: const Text('查询'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Switch(
                              value: _onlyFree,
                              onChanged: (v) => setState(() => _onlyFree = v),
                            ),
                            const SizedBox(width: 4),
                            const Text('仅看空闲教室'),
                            const Spacer(),
                            if (_rooms != null)
                              Text(
                                '匹配 ${filtered.length} / ${_rooms!.length} 间',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: scheme.onSurfaceVariant),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_loadingMeta || _loadingRooms)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 42),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_needsLogin)
                    _buildLoginPrompt(context, liquidGlass, scheme)
                  else if (_errorMessage != null)
                    LiquidGlassCard(
                      enabled: liquidGlass,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text(
                            _errorMessage!,
                            style: TextStyle(color: scheme.error),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton(
                            onPressed: _loadMetaAndBuildings,
                            child: const Text('重试'),
                          ),
                        ],
                      ),
                    )
                  else if (_rooms == null)
                    LiquidGlassCard(
                      enabled: liquidGlass,
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          '选择校区、周次与星期后点击「查询」',
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ),
                    )
                  else if (filtered.isEmpty)
                    LiquidGlassCard(
                      enabled: liquidGlass,
                      padding: const EdgeInsets.all(28),
                      child: Center(
                        child: Text(
                          '当前筛选条件下暂无符合的教室',
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ),
                    )
                  else
                    for (final room in filtered)
                      _buildRoomCard(
                        context,
                        room: room,
                        liquidGlass: liquidGlass,
                        scheme: scheme,
                      ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildLoginPrompt(
    BuildContext context,
    bool liquidGlass,
    ColorScheme scheme,
  ) {
    return LiquidGlassCard(
      enabled: liquidGlass,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Icon(Icons.lock_outline_rounded, size: 42, color: scheme.primary),
          const SizedBox(height: 10),
          Text(
            _errorMessage ?? '需登录教务会话后实时查询全校空教室',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _openLogin,
            icon: const Icon(Icons.login_rounded),
            label: const Text('前往登录教务'),
          ),
        ],
      ),
    );
  }

  Widget _buildRoomCard(
    BuildContext context, {
    required ClassroomStatus room,
    required bool liquidGlass,
    required ColorScheme scheme,
  }) {
    final freeSelected = _isRoomFreeInSelectedPeriod(room);
    return LiquidGlassCard(
      enabled: liquidGlass,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _showRoomOccupancySheet(context, room),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      room.name,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                  if (room.capacity != null) ...[
                    Container(
                      margin: const EdgeInsets.only(right: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${room.capacity}座',
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: freeSelected
                          ? Colors.green.withValues(alpha: 0.16)
                          : scheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      freeSelected ? '空闲' : '部分空闲',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: freeSelected
                            ? Colors.green.shade800
                            : scheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final slot in room.slots)
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: slot.isFree
                              ? Colors.green.withValues(alpha: 0.15)
                              : scheme.errorContainer.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          slot.label.replaceAll('节', ''),
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: slot.isFree
                                ? Colors.green.shade800
                                : scheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showRoomOccupancySheet(BuildContext context, ClassroomStatus room) {
    final scheme = Theme.of(context).colorScheme;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${room.name}${room.capacity != null ? ' (${room.capacity}座)' : ''}',
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 12),
              for (final slot in room.slots)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 68,
                        child: Text(
                          slot.label,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          slot.isFree ? '空闲' : slot.occupiedText,
                          style: TextStyle(
                            color: slot.isFree
                                ? Colors.green.shade700
                                : scheme.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
