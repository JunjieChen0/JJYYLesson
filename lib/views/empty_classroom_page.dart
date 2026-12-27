import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/app_scope.dart';
import '../data/schedule_time_format.dart';
import '../models/classroom_availability.dart';
import '../services/njust_jwc_service.dart';
import '../services/njust_session.dart';
import '../widgets/liquid_glass.dart';
import 'login_page.dart';
import '../l10n/l10n.dart';
import 'campus_map_page.dart';
import 'classroom_timetable_page.dart';
import '../widgets/donate_action_button.dart';

class EmptyClassroomPage extends StatefulWidget {
  const EmptyClassroomPage({
    super.key,
    this.initialWeek,
    this.initialWeekday,
    this.initialBigSectionIndex,
    this.initialCampusId,
    this.isInitialBuilding,
  });

  final int? initialWeek;
  final int? initialWeekday;
  final int? initialBigSectionIndex;

  /// Replaces the campus chosen last time.
  final String? initialCampusId;

  /// Tells by its name the building to start with. The one chosen last time
  /// stays if the school has no such building.
  final bool Function(String buildingName)? isInitialBuilding;

  @override
  State<EmptyClassroomPage> createState() => _EmptyClassroomPageState();
}

class _EmptyClassroomPageState extends State<EmptyClassroomPage> {
  static const String _prefCampusKey = 'empty_classroom_last_campus';
  static const String _prefBuildingKey = 'empty_classroom_last_building';

  List<String> get _weekdays =>
      [for (var d = 1; d <= 7; d++) context.l10n.weekdayShort(d)];

  final _keywordCtrl = TextEditingController();

  List<CampusOption> _campuses = ClassroomQueryMeta.defaultCampuses;
  List<BuildingOption> _buildings = const [];
  String _selectedSemester = '';
  String _selectedCampusId = ClassroomQueryMeta.defaultCampuses.first.id;
  String _selectedBuildingId = '';
  int _selectedWeek = 1;
  int _selectedWeekday = 1;
  int _periodFilterIndex = -1; // -1 = 有空闲时段, 0..4 = 对应大节
  bool _onlyFree = true;

  bool _loadingMeta = false;
  bool _loadingRooms = false;
  bool _needsLogin = false;
  String? _errorMessage;
  List<ClassroomStatus>? _rooms;
  bool _initialized = false;
  bool _initialBuildingUsed = false;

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
    final computedWeek = controller.scheduleViewModel.schedule
        .currentWeekForDate(
          now,
          overrideStart: effectiveStart,
          maxWeeks: s.totalWeeks,
        );
    _selectedWeek = (widget.initialWeek ?? computedWeek).clamp(1, s.totalWeeks);
    _selectedWeekday = (widget.initialWeekday ?? now.weekday).clamp(1, 7);
    final initPeriod = widget.initialBigSectionIndex;
    if (initPeriod != null && initPeriod >= 0 && initPeriod < 5) {
      _periodFilterIndex = initPeriod;
    }
    _selectedSemester = controller.scheduleViewModel.schedule.semester;

    if (controller.loginViewModel.hasSessionCookies) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadSavedSelectionThenMeta();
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

  Future<void> _loadSavedSelectionThenMeta() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedCampus = prefs.getString(_prefCampusKey) ?? '';
      final savedBuilding = prefs.getString(_prefBuildingKey) ?? '';
      if (mounted) {
        setState(() {
          if (savedCampus.isNotEmpty) _selectedCampusId = savedCampus;
          if (savedBuilding.isNotEmpty) _selectedBuildingId = savedBuilding;
        });
      }
    } catch (_) {}
    final initialCampus = widget.initialCampusId;
    if (mounted && initialCampus != null) {
      setState(() => _selectedCampusId = initialCampus);
    }
    if (mounted) {
      await _loadMetaAndBuildings();
    }
  }

  Future<void> _persistSelection() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefCampusKey, _selectedCampusId);
      await prefs.setString(_prefBuildingKey, _selectedBuildingId);
    } catch (_) {}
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
      final meta = await controller.loginViewModel
          .runWithAutoRelogin(jwc.fetchClassroomQueryMeta);
      if (!mounted) return;
      final campuses = meta.campuses;
      final campusId = campuses.any((c) => c.id == _selectedCampusId)
          ? _selectedCampusId
          : campuses.first.id;
      final buildings = await controller.loginViewModel
          .runWithAutoRelogin(() => jwc.fetchBuildingsForCampus(campusId));
      if (!mounted) return;
      final wanted = _initialBuildingUsed || widget.isInitialBuilding == null
          ? null
          : buildings
              .where((b) => widget.isInitialBuilding!(b.name))
              .firstOrNull;
      _initialBuildingUsed = true;
      final validBuildingId = wanted?.id ??
          (buildings.any((b) => b.id == _selectedBuildingId)
              ? _selectedBuildingId
              : '');
      setState(() {
        _campuses = campuses;
        _selectedCampusId = campusId;
        _buildings = buildings;
        _selectedBuildingId = validBuildingId;
        if (meta.selectedSemester.isNotEmpty) {
          _selectedSemester = meta.selectedSemester;
        }
        _loadingMeta = false;
      });
      await _persistSelection();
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
        _errorMessage = context.l10n.emptyRoom7(e);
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
    await _persistSelection();
    if (!mounted) return;
    try {
      final controller = AppScope.of(context);
      final jwc = NjustJwcService(controller.session);
      final buildings = await controller.loginViewModel
          .runWithAutoRelogin(() => jwc.fetchBuildingsForCampus(campusId));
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
        _errorMessage = context.l10n.emptyRoom8(e);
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
      var rooms = await controller.loginViewModel.runWithAutoRelogin(
        () => jwc.fetchClassroomOccupancy(
          semester: _selectedSemester,
          campusId: _selectedCampusId,
          buildingId: _selectedBuildingId,
          week: _selectedWeek,
          weekday: _selectedWeekday,
        ),
      );

      if (_periodFilterIndex >= 0 &&
          _periodFilterIndex < ClassroomStatus.bigSectionDefs.length) {
        final def = ClassroomStatus.bigSectionDefs[_periodFilterIndex];
        try {
          final supplementary =
              await controller.loginViewModel.runWithAutoRelogin(
            () => jwc.fetchFreeClassroomsViaJsjy(
              semester: _selectedSemester,
              campusId: _selectedCampusId,
              buildingId: _selectedBuildingId,
              week: _selectedWeek,
              weekday: _selectedWeekday,
              startSection: def.start,
              endSection: def.end,
            ),
          );
          if (supplementary.isNotEmpty) {
            String key(ClassroomStatus r) => r.name.trim().toLowerCase();
            final free = supplementary.map(key).toSet();
            // The free list settles rooms whose period was unknown so far.
            final settled = rooms
                .where(
                  (r) =>
                      !free.contains(key(r)) ||
                      !r.isUnknownForRange(def.start, def.end),
                )
                .toList();
            final known = settled.map(key).toSet();
            rooms = [
              ...settled,
              ...supplementary.where((r) => !known.contains(key(r))),
            ];
          }
        } on IdsLoginException {
          rethrow;
        } catch (e) {
          controller.session.log.warn('JWC', 'jsjy_query2 补充空教室失败（已忽略）: $e');
        }
      }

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
        _errorMessage = context.l10n.emptyRoom10(e);
      });
    }
  }

  Future<void> _openLogin() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const LoginPage(isGate: false)),
    );
    if (mounted && AppScope.of(context).loginViewModel.hasSessionCookies) {
      await (_initialBuildingUsed
          ? _loadMetaAndBuildings()
          : _loadSavedSelectionThenMeta());
    }
  }

  void _applyQuickPreset({required bool isNow, bool tomorrow = false}) {
    final controller = AppScope.of(context);
    final s = controller.settingsViewModel.settings;
    final effectiveStart = controller.scheduleViewModel.schedule
        .effectiveSemesterStart(overrideStart: s.semesterStartDate);
    final now = ScheduleTimeFormat.nowBeijing();
    final targetDate = tomorrow
        ? DateTime(now.year, now.month, now.day + 1)
        : DateTime(now.year, now.month, now.day);
    final mapped = controller.scheduleViewModel.schedule.weekAndDayForDate(
      targetDate,
      overrideStart: effectiveStart,
      maxWeeks: s.totalWeeks,
    );

    int nextPeriod = _periodFilterIndex;
    if (isNow) {
      final nowMin = now.hour * 60 + now.minute;
      nextPeriod = 4;
      for (var i = 0; i < ClassroomStatus.bigSectionDefs.length; i++) {
        final def = ClassroomStatus.bigSectionDefs[i];
        final endClock = ScheduleTimeFormat.sectionAt(def.end).end;
        final hm = ScheduleTimeFormat.parseHm(endClock);
        if (nowMin <= hm.$1 * 60 + hm.$2) {
          nextPeriod = i;
          break;
        }
      }
    } else {
      nextPeriod = -1;
    }

    setState(() {
      _selectedWeek = mapped.week.clamp(1, s.totalWeeks);
      _selectedWeekday = mapped.weekday.clamp(1, 7);
      _periodFilterIndex = nextPeriod;
    });
    if (!_needsLogin) _queryClassrooms();
  }

  List<ClassroomStatus> _filteredRooms() {
    final source = _rooms ?? const <ClassroomStatus>[];
    final kw = _keywordCtrl.text.trim().toLowerCase();
    return source.where((room) {
      if (kw.isNotEmpty &&
          !room.name.toLowerCase().contains(kw) &&
          !room.buildingName.toLowerCase().contains(kw)) {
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

  String _roomLabel(ClassroomStatus room) {
    if (_isRoomFreeInSelectedPeriod(room)) return context.l10n.emptyRoom34;
    final defs = ClassroomStatus.bigSectionDefs;
    final isPeriodSelected =
        _periodFilterIndex >= 0 && _periodFilterIndex < defs.length;
    final first = isPeriodSelected ? defs[_periodFilterIndex] : defs.first;
    final last = isPeriodSelected ? first : defs.last;
    return room.isUnknownForRange(first.start, last.end)
        ? context.l10n.emptyRoomUnknown
        : context.l10n.emptyRoom35;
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
                title: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(context.l10n.emptyRoom11),
                ),
                actions: [
                  IconButton(
                    tooltip: context.l10n.emptyRoom12,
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
                  const DonateActionButton(),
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
                              context.l10n.emptyRoom13,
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
                        DropdownButtonFormField<String>(
                          initialValue: _buildings.any(
                            (b) => b.id == _selectedBuildingId,
                          )
                              ? _selectedBuildingId
                              : '',
                          isExpanded: true,
                          decoration: InputDecoration(
                            isDense: true,
                            labelText: context.l10n.emptyRoom14,
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                          items: [
                            DropdownMenuItem<String>(
                              value: '',
                              child: Text(context.l10n.emptyRoom15),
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
                            _persistSelection();
                            if (!_needsLogin) _queryClassrooms();
                          },
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          runSpacing: 4,
                          children: [
                            Text(
                              context.l10n.emptyRoom16,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            const SizedBox(width: 8),
                            ActionChip(
                              visualDensity: VisualDensity.compact,
                              avatar: const Icon(Icons.bolt_rounded, size: 16),
                              label: Text(context.l10n.emptyRoom17),
                              onPressed: () => _applyQuickPreset(isNow: true),
                            ),
                            const SizedBox(width: 6),
                            ActionChip(
                              visualDensity: VisualDensity.compact,
                              label: Text(context.l10n.emptyRoom18),
                              onPressed: () => _applyQuickPreset(isNow: false),
                            ),
                            const SizedBox(width: 6),
                            ActionChip(
                              visualDensity: VisualDensity.compact,
                              label: Text(context.l10n.emptyRoom19),
                              onPressed: () => _applyQuickPreset(
                                isNow: false,
                                tomorrow: true,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                initialValue: _selectedWeek.clamp(1, totalWeeks),
                                isExpanded: true,
                                decoration: InputDecoration(
                                  isDense: true,
                                  labelText: context.l10n.emptyRoom20,
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                ),
                                items: [
                                  for (var w = 1; w <= totalWeeks; w++)
                                    DropdownMenuItem<int>(
                                      value: w,
                                      child: Text(context.l10n.emptyRoom21(w)),
                                    ),
                                ],
                                onChanged: (w) {
                                  if (w == null) return;
                                  setState(() => _selectedWeek = w);
                                  if (!_needsLogin) _queryClassrooms();
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                initialValue: _selectedWeekday,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  isDense: true,
                                  labelText: context.l10n.emptyRoom22,
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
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
                                  if (!_needsLogin) _queryClassrooms();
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
                                label: Text(context.l10n.emptyRoom23),
                                selected: _periodFilterIndex == -1,
                                onSelected: (_) {
                                  final changed = _periodFilterIndex != -1;
                                  setState(() => _periodFilterIndex = -1);
                                  if (changed && !_needsLogin) {
                                    _queryClassrooms();
                                  }
                                },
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
                                  onSelected: (_) {
                                    final changed = _periodFilterIndex != i;
                                    setState(() => _periodFilterIndex = i);
                                    if (changed && !_needsLogin) {
                                      _queryClassrooms();
                                    }
                                  },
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
                                  hintText: context.l10n.emptyRoom24,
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
                              label: Text(context.l10n.emptyRoom25),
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
                            Text(context.l10n.emptyRoom26),
                            const Spacer(),
                            if (_rooms != null)
                              Text(
                                context.l10n.emptyRoom27(filtered.length, _rooms!.length),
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
                            child: Text(context.l10n.emptyRoom28),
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
                          context.l10n.emptyRoom29,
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
                          context.l10n.emptyRoom30,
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
            _errorMessage ?? context.l10n.emptyRoom31,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _openLogin,
            icon: const Icon(Icons.login_rounded),
            label: Text(context.l10n.emptyRoom32),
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          room.name,
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        if (room.buildingName.isNotEmpty)
                          Text(
                            room.buildingName,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                      ],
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
                        context.l10n.emptyRoom33('${room.capacity}'),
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
                      _roomLabel(room),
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
                              : (slot.isUnknown
                                  ? scheme.surfaceContainerHighest
                                      .withValues(alpha: 0.65)
                                  : scheme.errorContainer
                                      .withValues(alpha: 0.65)),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          slot.label.replaceAll(context.l10n.emptyRoom37, ''),
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: slot.isFree
                                ? Colors.green.shade800
                                : (slot.isUnknown
                                    ? scheme.onSurfaceVariant
                                    : scheme.onErrorContainer),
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

  BuildingOption? _buildingOf(ClassroomStatus room) =>
      _buildings.where((b) => b.id == _selectedBuildingId).firstOrNull ??
      buildingOfRoom(room.name, _buildings);

  void _openWeek(ClassroomStatus room) {
    final building = _buildingOf(room);
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ClassroomTimetablePage(
          roomName: room.name,
          semester: _selectedSemester,
          campusId: _selectedCampusId,
          buildingId: building?.id ?? '',
          initialWeek: _selectedWeek,
          inJiangyin: _isInJiangyin(building),
        ),
      ),
    );
  }

  bool _isInJiangyin(BuildingOption? building) =>
      _selectedCampusId == '4y' || (building?.name.contains('江阴') ?? false);

  void _openMap(ClassroomStatus room) => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => CampusMapPage(
            classroom: room.name,
            classroomInJiangyin: _isInJiangyin(_buildingOf(room)),
          ),
        ),
      );

  void _showRoomOccupancySheet(BuildContext context, ClassroomStatus room) {
    final scheme = Theme.of(context).colorScheme;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                room.capacity != null ? context.l10n.emptyRoomNameWithSeats(room.name, room.capacity!) : room.name,
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              if (room.buildingName.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  room.buildingName,
                  style: Theme.of(ctx)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
              const SizedBox(height: 12),
              for (final slot in room.slots)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 112,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              slot.label,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              ScheduleTimeFormat.timeRangeFor(
                                slot.startSection,
                                slot.endSection,
                              ),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Text(
                          slot.isFree
                              ? context.l10n.emptyRoom40
                              : slot.isUnknown
                                  ? (room.fromFreeQuery
                                      ? context.l10n.emptyRoom41
                                      : context.l10n.emptyRoomUnknown)
                                  : slot.occupiedText,
                          style: TextStyle(
                            color: slot.isFree
                                ? Colors.green.shade700
                                : (slot.isUnknown
                                    ? scheme.onSurfaceVariant
                                    : scheme.error),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    key: const Key('room_whole_week'),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _openWeek(room);
                    },
                    icon: const Icon(Icons.calendar_view_week_outlined),
                    label: Text(ctx.l10n.roomWholeWeek),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _openMap(room);
                    },
                    icon: const Icon(Icons.map_outlined),
                    label: Text(ctx.l10n.roomOnMap),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
