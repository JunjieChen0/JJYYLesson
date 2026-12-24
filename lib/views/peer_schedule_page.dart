import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/app_scope.dart';
import '../data/schedule_time_format.dart';
import '../models/course_adjustment.dart';
import '../models/course_block_data.dart';
import '../services/gallery_saver_service.dart';
import '../services/peer_schedule_codec.dart';
import '../utils/live_clock.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/peer_qr_sheet.dart';
import 'empty_classroom_page.dart';
import '../l10n/l10n.dart';
import '../widgets/donate_action_button.dart';

class PeerSchedulePage extends StatefulWidget {
  const PeerSchedulePage({super.key});

  @override
  State<PeerSchedulePage> createState() => _PeerSchedulePageState();
}

class _PeerSchedulePageState extends State<PeerSchedulePage> {
  List<String> get _weekdayLabels =>
      [for (var d = 1; d <= 7; d++) context.l10n.weekdayShort(d)];

  static const List<int> _displaySections = [
    1,
    2,
    3,
    4,
    5,
    ScheduleTimeFormat.noonSection,
    6,
    7,
    8,
    9,
    10,
    11,
    12,
    13,
  ];

  bool _initialized = false;
  bool _includeSelf = true;
  int _selectedWeek = 1;
  int _currentWeek = 1;
  int _totalWeeks = 20;
  List<PeerScheduleProfile> _peers = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final controller = AppScope.of(context);
    final settings = controller.settingsViewModel.settings;
    final now = ScheduleTimeFormat.nowBeijing();
    final effectiveStart = controller.scheduleViewModel.schedule
        .effectiveSemesterStart(overrideStart: settings.semesterStartDate);
    _totalWeeks = settings.totalWeeks.clamp(1, 30);
    _currentWeek = controller.scheduleViewModel.schedule
        .currentWeekForDate(
          now,
          overrideStart: effectiveStart,
          maxWeeks: _totalWeeks,
        )
        .clamp(1, _totalWeeks);
    _selectedWeek = _currentWeek;
    _loadPeers();
  }

  Future<void> _loadPeers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(PeerScheduleCodec.prefsStorageKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      final loaded = decoded
          .whereType<Map>()
          .map((e) => PeerScheduleProfile.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      if (!mounted) return;
      setState(() => _peers = loaded);
    } catch (_) {}
  }

  Future<void> _persistPeers(List<PeerScheduleProfile> next) async {
    setState(() => _peers = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        PeerScheduleCodec.prefsStorageKey,
        jsonEncode(next.map((p) => p.toJson()).toList()),
      );
    } catch (_) {}
  }

  List<PeerScheduleProfile> _activeProfiles(PeerScheduleProfile selfProfile) {
    return [
      if (_includeSelf) selfProfile,
      for (final p in _peers)
        if (p.enabled) p,
    ];
  }

  Future<void> _openShareMyScheduleSheet() async {
    final controller = AppScope.of(context);
    final scheduleVm = controller.scheduleViewModel;
    final settings = controller.settingsViewModel.settings;
    final baseCourses = scheduleVm.allBaseCourses;
    if (baseCourses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.peer7)),
      );
      return;
    }

    final sid = controller.loginViewModel.lastStudentId.trim();
    final savedStudent = sid.isNotEmpty
        ? context.l10n.peer8(sid.substring(math.max(0, sid.length - 4)))
        : context.l10n.peer9;

    final copied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _PeerShareSheet(
        initialNickname: savedStudent,
        semester: scheduleVm.schedule.semester,
        baseCourses: baseCourses,
        adjustments: scheduleVm.adjustments,
        totalWeeks: settings.totalWeeks,
      ),
    );
    if (copied == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.peer10)),
      );
    }
  }

  Future<void> _openImportPeerDialog() async {
    final profile = await showDialog<PeerScheduleProfile>(
      context: context,
      builder: (_) => const _PeerImportDialog(),
    );
    if (profile == null) return;
    await _addImportedProfile(profile);
  }

  Future<void> _addImportedProfile(PeerScheduleProfile profile) async {
    final duplicate = _peers.any((p) => p.nickname == profile.nickname);
    if (duplicate) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(context.l10n.peer11),
          content: Text(context.l10n.peer12(profile.nickname)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.l10n.peer13),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(context.l10n.peer14),
            ),
          ],
        ),
      );
      if (confirm != true || !mounted) return;
    }
    final updated = [
      ..._peers.where((p) => p.nickname != profile.nickname),
      profile,
    ];
    await _persistPeers(updated);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.peer15(profile.nickname, profile.slots.length)),
      ),
    );
  }

  Future<void> _scanQrAndImport() async {
    final sys = AppScope.of(context).systemIntegrationService;
    try {
      final raw = await sys.scanQrCode();
      if (raw == null || !mounted) return;
      final profile = PeerScheduleCodec.decode(raw);
      await _addImportedProfile(profile);
    } on PlatformException catch (e) {
      if (mounted) {
        final msg = (e.message ?? '').trim().isNotEmpty
            ? e.message!.trim()
            : e.code;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.peer16(msg))),
        );
      }
    } on FormatException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.peer16(e.message))),
        );
      }
    }
  }

  int? _bigSectionIndexForSection(int section) {
    if (section >= 1 && section <= 3) return 0;
    if (section >= 4 && section <= 5) return 1;
    if (section >= 6 && section <= 7) return 2;
    if (section >= 8 && section <= 10) return 3;
    if (section >= 11 && section <= 13) return 4;
    return null;
  }

  void _openEmptyClassroom({
    required int weekday,
    required int? bigSectionIndex,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => EmptyClassroomPage(
          initialWeek: _selectedWeek,
          initialWeekday: weekday,
          initialBigSectionIndex: bigSectionIndex,
        ),
      ),
    );
  }

  void _showSlotDetailSheet({
    required int weekday,
    required int section,
    required List<PeerScheduleProfile> activeProfiles,
  }) {
    final secInfo = ScheduleTimeFormat.sectionAt(section);
    final secLabel = ScheduleTimeFormat.isNoonSection(section)
        ? context.l10n.peer17
        : context.l10n.peer18(section);
    final freeProfiles = <PeerScheduleProfile>[];
    final busyEntries = <({PeerScheduleProfile profile, List<PeerBusySlot> slots})>[];

    for (final profile in activeProfiles) {
      final matched = profile.busyAt(
        week: _selectedWeek,
        weekday: weekday,
        section: section,
      );
      if (matched.isEmpty) {
        freeProfiles.add(profile);
      } else {
        busyEntries.add((profile: profile, slots: matched));
      }
    }

    final bigIdx = _bigSectionIndexForSection(section);

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.l10n.peer19(_selectedWeek, _weekdayLabels[weekday - 1], secLabel, secInfo.start, secInfo.end),
                      style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                context.l10n.peer20(freeProfiles.length, activeProfiles.length),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.green.shade700,
                ),
              ),
              const SizedBox(height: 6),
              if (freeProfiles.isEmpty)
                Text(
                  context.l10n.peer21,
                  style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                )
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final p in freeProfiles)
                      Chip(
                        avatar: Icon(
                          Icons.check_circle_outline,
                          size: 16,
                          color: Colors.green.shade700,
                        ),
                        label: Text(p.nickname),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
              const SizedBox(height: 12),
              Text(
                context.l10n.peer22(busyEntries.length, activeProfiles.length),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: scheme.error,
                ),
              ),
              const SizedBox(height: 6),
              if (busyEntries.isEmpty)
                Text(
                  context.l10n.peer23,
                  style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                )
              else
                for (final entry in busyEntries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        Text(
                          context.l10n.peerBusyPrefix(entry.profile.nickname),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            entry.profile.privacyOnly
                                ? context.l10n.peer24
                                : entry.slots
                                    .map((s) {
                                      final room = s.classroom.isNotEmpty
                                          ? ' @ ${s.classroom}'
                                          : '';
                                      final name = s.courseName.isNotEmpty
                                          ? s.courseName
                                          : context.l10n.peer25;
                                      return '$name$room';
                                    })
                                    .join(' / '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  key: const ValueKey('peer_slot_find_room_btn'),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _openEmptyClassroom(
                      weekday: weekday,
                      bigSectionIndex: bigIdx,
                    );
                  },
                  icon: const Icon(Icons.meeting_room_outlined, size: 18),
                  label: Text(context.l10n.peer26),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<({int weekday, BigSectionPeriod period})> _recommendedFreePeriods(
    List<PeerScheduleProfile> activeProfiles,
  ) {
    final allFree = PeerScheduleCodec.findAllFreeBigSections(
      week: _selectedWeek,
      activeProfiles: activeProfiles,
    );
    // Prioritize Mon-Fri daytime big sections (1..4), then evening & weekend.
    allFree.sort((a, b) {
      final aWorkDay = a.weekday <= 5 && a.period.index <= 4 ? 0 : 1;
      final bWorkDay = b.weekday <= 5 && b.period.index <= 4 ? 0 : 1;
      if (aWorkDay != bWorkDay) return aWorkDay.compareTo(bWorkDay);
      final wd = a.weekday.compareTo(b.weekday);
      if (wd != 0) return wd;
      return a.period.index.compareTo(b.period.index);
    });
    return allFree.take(6).toList();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final scheduleVm = controller.scheduleViewModel;
    final settingsVm = controller.settingsViewModel;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: Listenable.merge([scheduleVm, settingsVm, liveClock]),
      builder: (context, _) {
        final liquidGlass = settingsVm.settings.liquidGlass;
        final totalWeeks = settingsVm.settings.totalWeeks.clamp(1, 30);
        if (_totalWeeks != totalWeeks) {
          _totalWeeks = totalWeeks;
          if (_selectedWeek > totalWeeks) _selectedWeek = totalWeeks;
        }

        final selfProfile = PeerScheduleCodec.buildSelfProfile(
          nickname: context.l10n.peerSelfNickname,
          semester: scheduleVm.schedule.semester,
          baseCourses: scheduleVm.allBaseCourses,
          adjustments: scheduleVm.adjustments,
          totalWeeks: totalWeeks,
        );
        final activeProfiles = _activeProfiles(selfProfile);
        final recommended = _recommendedFreePeriods(activeProfiles);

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
                  child: Text(context.l10n.peer27),
                ),
                actions: [
                  IconButton(
                    key: const ValueKey('peer_share_my_btn'),
                    tooltip: context.l10n.peer28,
                    icon: const Icon(Icons.qr_code_2_rounded),
                    onPressed: _openShareMyScheduleSheet,
                  ),
                  IconButton(
                    key: const ValueKey('peer_scan_qr_btn'),
                    tooltip: context.l10n.peer29,
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                    onPressed: _scanQrAndImport,
                  ),
                  IconButton(
                    key: const ValueKey('peer_import_btn'),
                    tooltip: context.l10n.peer30,
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    onPressed: _openImportPeerDialog,
                  ),
                  const DonateActionButton(),
                ],
              ),
              body: ListView(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 28),
                children: [
                  // Participants selector card.
                  LiquidGlassCard(
                    enabled: liquidGlass,
                    borderRadius: 16,
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                context.l10n.peer31(activeProfiles.length),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                            if (_peers.isEmpty)
                              Text(
                                context.l10n.peer32,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: scheme.onSurfaceVariant),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            FilterChip(
                              label: Text(context.l10n.peer33(selfProfile.slots.length)),
                              selected: _includeSelf,
                              visualDensity: VisualDensity.compact,
                              onSelected: (v) =>
                                  setState(() => _includeSelf = v),
                            ),
                            for (final peer in _peers)
                              InputChip(
                                label: Text(
                                  peer.privacyOnly
                                      ? context.l10n.peer34(peer.nickname)
                                      : peer.nickname,
                                ),
                                selected: peer.enabled,
                                visualDensity: VisualDensity.compact,
                                onSelected: (v) {
                                  final next = [
                                    for (final p in _peers)
                                      if (p.id == peer.id)
                                        p.copyWith(enabled: v)
                                      else
                                        p,
                                  ];
                                  _persistPeers(next);
                                },
                                onDeleted: () {
                                  _persistPeers(
                                    _peers
                                        .where((p) => p.id != peer.id)
                                        .toList(),
                                  );
                                },
                              ),
                            ActionChip(
                              key: const ValueKey('peer_add_chip'),
                              avatar: const Icon(Icons.add, size: 16),
                              label: Text(context.l10n.peer35),
                              visualDensity: VisualDensity.compact,
                              onPressed: _openImportPeerDialog,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Week navigator & recommended shared free slots.
                  LiquidGlassCard(
                    enabled: liquidGlass,
                    borderRadius: 16,
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: _selectedWeek > 1
                                  ? () => setState(() => _selectedWeek--)
                                  : null,
                              icon: const Icon(Icons.chevron_left),
                            ),
                            Text(
                              context.l10n.peer36(_selectedWeek),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            if (_selectedWeek == _currentWeek)
                              Padding(
                                padding: const EdgeInsets.only(left: 6),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.primaryContainer,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    context.l10n.peer37,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: scheme.onPrimaryContainer,
                                    ),
                                  ),
                                ),
                              )
                            else
                              TextButton(
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                ),
                                onPressed: () =>
                                    setState(() => _selectedWeek = _currentWeek),
                                child: Text(context.l10n.peer38),
                              ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: _selectedWeek < _totalWeeks
                                  ? () => setState(() => _selectedWeek++)
                                  : null,
                              icon: const Icon(Icons.chevron_right),
                            ),
                          ],
                        ),
                        if (activeProfiles.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            recommended.isEmpty
                                ? context.l10n.peer39(_selectedWeek)
                                : context.l10n.peer40,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                          if (recommended.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            SizedBox(
                              height: 32,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: recommended.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 6),
                                itemBuilder: (context, idx) {
                                  final item = recommended[idx];
                                  return ActionChip(
                                    avatar: Icon(
                                      Icons.event_available_rounded,
                                      size: 14,
                                      color: Colors.green.shade700,
                                    ),
                                    label: Text(
                                      '${_weekdayLabels[item.weekday - 1]} ${item.period.label}(${item.period.startSection}-${item.period.endSection})',
                                      style: const TextStyle(fontSize: 11.5),
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () => _openEmptyClassroom(
                                      weekday: item.weekday,
                                      bigSectionIndex: item.period.index - 1,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // 7x14 Joint Free-Time Heatmap Matrix.
                  if (activeProfiles.isEmpty)
                    LiquidGlassCard(
                      enabled: liquidGlass,
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Text(context.l10n.peer41),
                      ),
                    )
                  else
                    LiquidGlassCard(
                      enabled: liquidGlass,
                      borderRadius: 16,
                      padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
                      child: Column(
                        children: [
                          // Weekday header row.
                          Row(
                            children: [
                              SizedBox(
                                width: 32,
                                child: Center(
                                  child: Text(
                                    context.l10n.peer42,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              for (final label in _weekdayLabels)
                                Expanded(
                                  child: Center(
                                    child: Text(
                                      label,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          for (final sec in _displaySections) ...[
                            if (sec == 6 || sec == 11)
                              const SizedBox(height: 4),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 1.5),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 32,
                                    child: Center(
                                      child: Text(
                                        sec == ScheduleTimeFormat.noonSection
                                            ? context.l10n.peer43
                                            : '$sec',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ),
                                  for (var wd = 1; wd <= 7; wd++)
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 1.5,
                                        ),
                                        child: _HeatmapCell(
                                          key: ValueKey('peer_cell_${wd}_$sec'),
                                          activeCount: activeProfiles.length,
                                          freeCount: activeProfiles
                                              .where(
                                                (p) => p
                                                    .busyAt(
                                                      week: _selectedWeek,
                                                      weekday: wd,
                                                      section: sec,
                                                    )
                                                    .isEmpty,
                                              )
                                              .length,
                                          isDark: isDark,
                                          scheme: scheme,
                                          onTap: () => _showSlotDetailSheet(
                                            weekday: wd,
                                            section: sec,
                                            activeProfiles: activeProfiles,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HeatmapCell extends StatelessWidget {
  const _HeatmapCell({
    super.key,
    required this.activeCount,
    required this.freeCount,
    required this.isDark,
    required this.scheme,
    required this.onTap,
  });

  final int activeCount;
  final int freeCount;
  final bool isDark;
  final ColorScheme scheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final allFree = freeCount == activeCount;
    final allBusy = freeCount == 0;

    final Color bgColor;
    final Color textColor;
    final String text;

    if (allFree) {
      bgColor = (isDark ? const Color(0xFF14532D) : const Color(0xFFDCFCE7))
          .withValues(alpha: isDark ? 0.85 : 0.95);
      textColor = isDark ? const Color(0xFF86EFAC) : const Color(0xFF166534);
      text = activeCount == 1 ? context.l10n.peer44 : context.l10n.peer45;
    } else if (allBusy) {
      bgColor = (isDark ? const Color(0xFF4C1D24) : const Color(0xFFFEE2E2))
          .withValues(alpha: isDark ? 0.55 : 0.72);
      textColor = isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B);
      text = context.l10n.peer46;
    } else {
      bgColor = (isDark ? const Color(0xFF78350F) : const Color(0xFFFEF3C7))
          .withValues(alpha: isDark ? 0.65 : 0.90);
      textColor = isDark ? const Color(0xFFFDE68A) : const Color(0xFF92400E);
      text = '$freeCount/$activeCount';
    }

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: SizedBox(
          height: 26,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: allFree ? FontWeight.w700 : FontWeight.w600,
                    color: textColor,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PeerShareSheet extends StatefulWidget {
  const _PeerShareSheet({
    required this.initialNickname,
    required this.semester,
    required this.baseCourses,
    required this.adjustments,
    required this.totalWeeks,
  });

  final String initialNickname;
  final String semester;
  final List<CourseBlockData> baseCourses;
  final List<CourseAdjustment> adjustments;
  final int totalWeeks;

  @override
  State<_PeerShareSheet> createState() => _PeerShareSheetState();
}

class _PeerShareSheetState extends State<_PeerShareSheet> {
  late final TextEditingController _nameCtrl;
  final GlobalKey _qrBoundaryKey = GlobalKey();
  bool _privacyOnly = true;
  bool _savingQr = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialNickname);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveQrToGallery() async {
    setState(() => _savingQr = true);
    try {
      final png = await captureBoundaryPngBytes(_qrBoundaryKey);
      if (png == null || png.isEmpty) return;
      final res = await GallerySaverService.saveImage(
        bytes: Uint8List.fromList(png),
        fileName: 'JJYY_PeerQR_${DateTime.now().millisecondsSinceEpoch}.png',
        mimeType: 'image/png',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _savingQr = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final token = PeerScheduleCodec.encodeCompactV2(
      nickname: _nameCtrl.text,
      semester: widget.semester,
      baseCourses: widget.baseCourses,
      adjustments: widget.adjustments,
      totalWeeks: widget.totalWeeks,
      privacyOnly: _privacyOnly,
    );
    final message = PeerScheduleCodec.formatShareMessage(
      nickname: _nameCtrl.text,
      token: token,
      privacyOnly: _privacyOnly,
    );
    final canEncodeQr = QrMatrixWidget.canEncode(token);
    final scheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.peer47,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            context.l10n.peer48,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 12),
          Center(
            child: RepaintBoundary(
              key: _qrBoundaryKey,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.black12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    QrMatrixWidget(data: token, size: 216),
                    const SizedBox(height: 8),
                    Text(
                      context.l10n.peerCompareCode(_nameCtrl.text.trim().isEmpty ? context.l10n.peerClassmate : _nameCtrl.text.trim()),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nameCtrl,
            decoration: InputDecoration(
              labelText: context.l10n.peer50,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 6),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(context.l10n.peer51),
            subtitle: Text(context.l10n.peer52),
            value: _privacyOnly,
            onChanged: (v) => setState(() => _privacyOnly = v),
          ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed:
                      (_savingQr || !canEncodeQr) ? null : _saveQrToGallery,
                  icon: _savingQr
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download_outlined, size: 18),
                  label: Text(context.l10n.peer53),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  key: const ValueKey('peer_copy_token_btn'),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: message));
                    if (!context.mounted) return;
                    Navigator.pop(context, true);
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: Text(context.l10n.peer54(token.length)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PeerImportDialog extends StatefulWidget {
  const _PeerImportDialog();

  @override
  State<_PeerImportDialog> createState() => _PeerImportDialogState();
}

class _PeerImportDialogState extends State<_PeerImportDialog> {
  final TextEditingController _ctrl = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.peer55),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.peer56,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey('peer_import_text_field'),
              controller: _ctrl,
              minLines: 3,
              maxLines: 5,
              decoration: InputDecoration(
                hintText: context.l10n.peer57,
                errorText: _errorText,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () async {
                final data = await Clipboard.getData(Clipboard.kTextPlain);
                final text = data?.text?.trim() ?? '';
                if (text.isNotEmpty && mounted) {
                  _ctrl.text = text;
                  setState(() => _errorText = null);
                }
              },
              icon: const Icon(Icons.content_paste_rounded, size: 17),
              label: Text(context.l10n.peer58),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.peer59),
        ),
        FilledButton(
          key: const ValueKey('peer_import_confirm_btn'),
          onPressed: () {
            try {
              final profile = PeerScheduleCodec.decode(_ctrl.text);
              Navigator.pop(context, profile);
            } on FormatException catch (e) {
              setState(() => _errorText = e.message);
            }
          },
          child: Text(context.l10n.peer60),
        ),
      ],
    );
  }
}
