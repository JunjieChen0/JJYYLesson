import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/app_scope.dart';
import '../services/backup_service.dart';
import '../services/calendar_export_service.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/webdav_backup_card.dart';
import 'login_page.dart';
import '../l10n/l10n.dart';
import '../widgets/donate_action_button.dart';

class BackupPage extends StatelessWidget {
  const BackupPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final scheduleVm = controller.scheduleViewModel;
    final scoresVm = controller.scoresViewModel;
    final examsVm = controller.examsViewModel;
    final loginVm = controller.loginViewModel;
    final settingsVm = controller.settingsViewModel;
    final scheme = Theme.of(context).colorScheme;
    final syncFmt = DateFormat('MM-dd HH:mm');

    return ListenableBuilder(
      listenable: Listenable.merge([
        scheduleVm,
        scoresVm,
        examsVm,
        loginVm,
        settingsVm,
      ]),
      builder: (context, _) {
        final liquidGlass = settingsVm.settings.liquidGlass;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final syncedAt = scheduleVm.schedule.syncedAt;
        final avatarBytes = settingsVm.settings.decodeAvatarBytes();
        // Demo data lives only in memory: block anything that would import it
        // over real data or export/upload it as if it were the user's own.
        final isDemo = loginVm.isDemoMode;
        final subtitleParts = <String>[
          if (loginVm.lastStudentId.isNotEmpty)
            context.l10n.backup0(loginVm.lastStudentId)
          else
            context.l10n.backup1,
          if (syncedAt != null) context.l10n.backup2(syncFmt.format(syncedAt)),
        ];

        return Stack(
          fit: StackFit.expand,
          children: [
            if (liquidGlass) const LiquidGlassBackdrop(),
            Scaffold(
              backgroundColor: liquidGlass ? Colors.transparent : null,
              appBar: AppBar(
                flexibleSpace:
                    liquidGlass ? const LiquidGlassAppBarBackground() : null,
                title: Text(context.l10n.backup3),
                actions: const [DonateActionButton()],
              ),
              body: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              if (isDemo) ...[
                Card(
                  key: const ValueKey('backup_demo_notice'),
                  margin: EdgeInsets.zero,
                  color: scheme.tertiaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      context.l10n.backup4,
                      style: TextStyle(color: scheme.onTertiaryContainer),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              // Hero Sync Card
              LiquidGlassCard(
                enabled: liquidGlass,
                borderRadius: 20,
                tintColor: scheme.primaryContainer.withValues(
                  alpha: isDark ? 0.42 : 0.46,
                ),
                accentColor: scheme.primary,
                cardColor: scheme.primaryContainer,
                cardShape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: scheme.primary,
                            foregroundColor: scheme.onPrimary,
                            backgroundImage: avatarBytes != null
                                ? MemoryImage(avatarBytes)
                                : null,
                            child: avatarBytes == null
                                ? const Icon(Icons.school_rounded)
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.l10n.backup5,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: scheme.onPrimaryContainer,
                                      ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  subtitleParts.join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: scheme.onPrimaryContainer
                                            .withValues(alpha: 0.8),
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surface.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            _StatMetric(
                              label: context.l10n.backup6,
                              value: '${scheduleVm.allBaseCourses.length}',
                            ),
                            _StatMetric(
                              label: context.l10n.backup7,
                              value:
                                  '${scoresVm.baseScores.length + scoresVm.cetScores.length}',
                            ),
                            _StatMetric(
                              label: context.l10n.backup8,
                              value: '${examsVm.allExams.length}',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(
                                    builder: (_) => const LoginPage(isGate: false),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.sync_rounded),
                              label: Text(context.l10n.backup9),
                            ),
                          ),
                          if (loginVm.hasSessionCookies) ...[
                            const SizedBox(width: 10),
                            OutlinedButton.icon(
                              onPressed: loginVm.isBusy
                                  ? null
                                  : () async {
                                      final ok = await loginVm
                                          .syncWithExistingSession();
                                      if (!context.mounted) return;
                                      final msg = ok
                                          ? loginVm.statusMessage
                                          : (loginVm.errorMessage ?? context.l10n.backup10);
                                      final lowerMsg = msg.toLowerCase();
                                      final expired = !ok &&
                                          (loginVm.sessionExpired ||
                                              lowerMsg.contains(context.l10n.backup11.toLowerCase()) ||
                                              lowerMsg.contains(context.l10n.backup12.toLowerCase()));
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(msg),
                                          duration: Duration(
                                            seconds: expired ? 5 : 4,
                                          ),
                                          persist: false,
                                          action: expired
                                              ? SnackBarAction(
                                                  label: context.l10n.backup13,
                                                  onPressed: () {
                                                    if (!context.mounted) return;
                                                    Navigator.push(
                                                      context,
                                                      MaterialPageRoute<void>(
                                                        builder: (_) =>
                                                            const LoginPage(
                                                          isGate: false,
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                )
                                              : null,
                                        ),
                                      );
                                    },
                              icon: const Icon(Icons.refresh_rounded),
                              label: Text(context.l10n.backup14),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  context.l10n.backup15,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _QuickActionCard(
                      icon: Icons.upload_file_rounded,
                      title: context.l10n.backup16,
                      subtitle: context.l10n.backup17,
                      tint: scheme.primary,
                      liquidGlass: liquidGlass,
                      onTap: isDemo ? null : () => _importXls(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickActionCard(
                      icon: Icons.calendar_month_rounded,
                      title: context.l10n.backup18,
                      subtitle: context.l10n.backup19,
                      tint: scheme.tertiary,
                      liquidGlass: liquidGlass,
                      onTap: () => _exportIcs(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _QuickActionCard(
                      icon: Icons.backup_outlined,
                      title: context.l10n.backup20,
                      subtitle: context.l10n.backup21,
                      tint: scheme.secondary,
                      liquidGlass: liquidGlass,
                      onTap: isDemo ? null : () => _exportBackup(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickActionCard(
                      icon: Icons.restore_rounded,
                      title: context.l10n.backup22,
                      subtitle: context.l10n.backup23,
                      tint: scheme.primary,
                      liquidGlass: liquidGlass,
                      onTap: isDemo ? null : () => _importBackup(context),
                    ),
                  ),
                ],
              ),
              if (!isDemo) ...[
                const SizedBox(height: 12),
                WebDavBackupCard(
                  liquidGlass: liquidGlass,
                  onBuildBackupBytes: () => _buildBackupBytes(controller),
                  onRestoreBackupBytes: (bytes) =>
                      _restoreFromBytes(context, controller, bytes),
                ),
              ],
            ],
          ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _importXls(BuildContext context) async {
    final controller = AppScope.of(context);
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['xls', 'html', 'htm', 'csv'],
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final settings = controller.settingsViewModel.settings;
      final parsed = await controller.scheduleViewModel.importFromXlsBytes(
        bytes,
        fileName: file.name,
        overrideStart: settings.semesterStartDate,
        totalWeeks: settings.totalWeeks,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.backup24(parsed.courses.length))),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.backup25(e))),
        );
      }
    }
  }

  Uint8List _buildBackupBytes(AppController controller) {
    final payload = BackupPayload(
      schemaVersion: BackupService.currentSchemaVersion,
      exportedAt: DateTime.now(),
      schedule: controller.scheduleViewModel.schedule,
      customCourses: controller.scheduleViewModel.customCourses,
      adjustments: controller.scheduleViewModel.adjustments,
      scores: controller.scoresViewModel.baseScores,
      cetScores: controller.scoresViewModel.cetScores,
      exams: controller.examsViewModel.allExams,
      settings: controller.settingsViewModel.settings,
      courseNotes: controller.courseNotesViewModel.allNotes,
      agendaTasks: controller.agendaViewModel.tasks,
      reminderSettings: controller.systemIntegrationService.reminderSettings,
    );
    return BackupService.encodeBackupBytes(payload);
  }

  @visibleForTesting
  static Future<void> applyRestoredPayload(
    AppController controller,
    BackupPayload payload,
  ) async {
    final prevSettings = controller.settingsViewModel.settings;
    final prevSchedule = controller.scheduleViewModel.schedule;
    final prevCustomCourses =
        List.of(controller.scheduleViewModel.customCourses);
    final prevAdjustments = List.of(controller.scheduleViewModel.adjustments);
    final prevScores = List.of(controller.scoresViewModel.baseScores);
    final prevCetScores = List.of(controller.scoresViewModel.cetScores);
    final prevExams = List.of(controller.examsViewModel.allExams);
    final prevCourseNotes = List.of(controller.courseNotesViewModel.allNotes);
    final prevTasks = controller.agendaViewModel.tasks;
    final prevReminderSettings =
        controller.systemIntegrationService.reminderSettings;

    final safeSettings = payload.settings.copyWith(
      proxyBaseUrl: prevSettings.proxyBaseUrl,
    );
    final batch = BackupService.prepareRestorePrefsMap(
      payload,
      preservedProxyBaseUrl: prevSettings.proxyBaseUrl,
    );

    if (await controller.systemIntegrationService.commitFlutterPrefsBatch(batch)) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      await controller.settingsViewModel.initialize();
      final appliedSettings = controller.settingsViewModel.settings;
      await Future.wait([
        controller.scheduleViewModel.initialize(
          overrideStart: appliedSettings.semesterStartDate,
          totalWeeks: appliedSettings.totalWeeks,
          preserveSelection: false,
        ),
        controller.scoresViewModel.initialize(),
        controller.examsViewModel.initialize(),
        controller.courseNotesViewModel.initialize(),
        controller.agendaViewModel.initialize(),
        controller.systemIntegrationService.initialize(),
      ]);
      return;
    }

    try {
      await controller.settingsViewModel.update(safeSettings);
      await controller.scheduleViewModel.replaceAll(
        schedule: payload.schedule,
        customCourses: payload.customCourses,
        adjustments: payload.adjustments,
        overrideStart: safeSettings.semesterStartDate,
        totalWeeks: safeSettings.totalWeeks,
        recalculateWeek: true,
      );
      await controller.scoresViewModel.setScores(payload.scores);
      await controller.scoresViewModel.setCetScores(payload.cetScores);
      await controller.examsViewModel.replaceAll(
        synced: payload.exams.where((e) => !e.isCustom).toList(),
        custom: payload.exams.where((e) => e.isCustom).toList(),
      );
      await controller.courseNotesViewModel.replaceAll(payload.courseNotes);
      if (payload.agendaTasks case final tasks?) {
        await controller.agendaViewModel.replaceTasks(tasks);
      }
      if (payload.reminderSettings != null) {
        await controller.systemIntegrationService
            .updateReminderSettings(payload.reminderSettings!);
      }
    } catch (_) {
      Future<void> safeRevert(Future<void> Function() fn) async {
        try {
          await fn();
        } catch (_) {}
      }

      await safeRevert(() => controller.settingsViewModel.update(prevSettings));
      await safeRevert(
        () => controller.scheduleViewModel.replaceAll(
          schedule: prevSchedule,
          customCourses: prevCustomCourses,
          adjustments: prevAdjustments,
          overrideStart: prevSettings.semesterStartDate,
          totalWeeks: prevSettings.totalWeeks,
          recalculateWeek: true,
        ),
      );
      await safeRevert(() => controller.scoresViewModel.setScores(prevScores));
      await safeRevert(
        () => controller.scoresViewModel.setCetScores(prevCetScores),
      );
      await safeRevert(
        () => controller.examsViewModel.replaceAll(
          synced: prevExams.where((e) => !e.isCustom).toList(),
          custom: prevExams.where((e) => e.isCustom).toList(),
        ),
      );
      await safeRevert(
        () => controller.courseNotesViewModel.replaceAll(prevCourseNotes),
      );
      await safeRevert(
        () => controller.agendaViewModel.replaceTasks(prevTasks),
      );
      if (payload.reminderSettings != null) {
        await safeRevert(
          () => controller.systemIntegrationService
              .updateReminderSettings(prevReminderSettings),
        );
      }
      rethrow;
    }
  }

  /// Asks before restoring the backup file opened from another app.
  static Future<void> restoreIncoming(
    BuildContext context,
    AppController controller,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final bytes = await controller.systemIntegrationService.takeIncomingBackup();
    if (!context.mounted) return;
    if (controller.loginViewModel.isDemoMode) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.backupOpenDemo)));
      return;
    }
    try {
      if (bytes == null) throw const FormatException();
      await importBackupBytes(context, controller, bytes);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.backupOpenFailed)));
    }
  }

  static Future<bool> importBackupBytes(
    BuildContext context,
    AppController controller,
    Uint8List bytes,
  ) async {
    // Defense in depth: never half-restore into demo-mode (in-memory) VMs.
    if (controller.loginViewModel.isDemoMode) return false;
    final payload = BackupService.decodeBackupBytes(bytes);
    if (!context.mounted) return false;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.l10n.backupImportConfirmTitle),
        content: Text(
          [
            dialogContext.l10n.backupImportConfirmContent(
              payload.schedule?.courses.length ?? 0,
              payload.customCourses.length,
              payload.adjustments.length,
              payload.scores.length,
              payload.cetScores.length,
              payload.exams.length,
              payload.courseNotes.length,
            ),
            if (payload.agendaTasks case final tasks?)
              dialogContext.l10n.backupImportTasks(tasks.length),
          ].join('\n'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(dialogContext.l10n.backupImportConfirmCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(dialogContext.l10n.backupImportConfirmAction),
          ),
        ],
      ),
    );
    if (confirmed != true) return false;

    await applyRestoredPayload(controller, payload);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.backup26)),
      );
    }
    return true;
  }

  Future<void> _restoreFromBytes(
    BuildContext context,
    AppController controller,
    Uint8List bytes,
  ) async {
    // Defense in depth: never half-restore into demo-mode (in-memory) VMs.
    if (controller.loginViewModel.isDemoMode) return;
    final payload = BackupService.decodeBackupBytes(bytes);
    await applyRestoredPayload(controller, payload);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.backup26)),
      );
    }
  }

  Future<void> _exportBackup(BuildContext context) async {
    final controller = AppScope.of(context);
    try {
      final bytes = _buildBackupBytes(controller);
      final savedUri = await FilePicker.saveFile(
        fileName:
            'jjyy_schedule_backup_${DateTime.now().millisecondsSinceEpoch}.jjyybackup',
        bytes: bytes,
        mimeType: 'application/json',
        dialogTitle: context.l10n.backup27,
      );
      if (savedUri != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.backup28)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.backup29(e))),
        );
      }
    }
  }

  Future<void> _importBackup(BuildContext context) async {
    final controller = AppScope.of(context);
    try {
      final file = await FilePicker.pickFile();
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!context.mounted) return;
      await importBackupBytes(context, controller, bytes);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.backup30(e))),
        );
      }
    }
  }

  Future<void> _exportIcs(BuildContext context) async {
    final controller = AppScope.of(context);
    try {
      final settings = controller.settingsViewModel.settings;
      final ics = CalendarExportService.generateIcs(
        baseCourses: controller.scheduleViewModel.allBaseCourses,
        adjustments: controller.scheduleViewModel.adjustments,
        semesterStartDate: controller.scheduleViewModel.schedule
            .effectiveSemesterStart(overrideStart: settings.semesterStartDate),
        exams: controller.examsViewModel.allExams,
        totalWeeks: settings.totalWeeks,
      );
      final savedUri = await FilePicker.saveFile(
        fileName: 'njust_schedule.ics',
        bytes: Uint8List.fromList(utf8.encode(ics)),
        mimeType: 'text/calendar',
        dialogTitle: context.l10n.backup31,
      );
      if (savedUri != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.backup32)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.backup33(e))),
        );
      }
    }
  }
}

class _StatMetric extends StatelessWidget {
  const _StatMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: scheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: scheme.onPrimaryContainer.withValues(alpha: 0.78),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tint,
    required this.liquidGlass,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color tint;
  final bool liquidGlass;

  /// Null disables (and dims) the action.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Opacity(
      opacity: onTap == null ? 0.45 : 1,
      child: _buildCard(context, scheme),
    );
  }

  Widget _buildCard(BuildContext context, ColorScheme scheme) {
    return LiquidGlassCard(
      enabled: liquidGlass,
      borderRadius: 16,
      blurSigma: 18,
      accentColor: tint,
      cardColor: scheme.surfaceContainerLow,
      cardShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: tint.withValues(alpha: 0.14),
                foregroundColor: tint,
                child: Icon(icon, size: 20),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
