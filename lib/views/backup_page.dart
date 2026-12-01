import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../services/backup_service.dart';
import '../services/calendar_export_service.dart';
import 'diagnostic_page.dart';
import 'login_page.dart';

class BackupPage extends StatelessWidget {
  const BackupPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final scheduleVm = controller.scheduleViewModel;
    final loginVm = controller.loginViewModel;

    return Scaffold(
      appBar: AppBar(title: const Text('教务同步与本地备份')),
      body: ListenableBuilder(
        listenable: Listenable.merge([scheduleVm, loginVm]),
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              Card(
                child: ListTile(
                  leading: const Icon(Icons.school_rounded),
                  title: const Text('南理工教务同步 (IDS / WebVPN)'),
                  subtitle: Text(
                    loginVm.lastStudentId.isNotEmpty
                        ? '上次学号: ${loginVm.lastStudentId}'
                        : '使用统一身份认证自动拉取课表、成绩与考试',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const LoginPage(),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '本地课表与数据迁移',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 6),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.table_view_outlined),
                      title: const Text('导入 .xls / .html / .csv 课表'),
                      subtitle: const Text('支持教务处导出的强智课表文件'),
                      onTap: () => _importXls(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.save_alt_rounded),
                      title: const Text('导出 .jjyybackup 全量备份'),
                      subtitle: const Text('包含课表、自定义课程、调课、成绩、考试与设置'),
                      onTap: () => _exportBackup(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.restore_page_outlined),
                      title: const Text('从本地备份文件恢复'),
                      subtitle: const Text('兼容 .jjyybackup / .likecheng / .json 备份包'),
                      onTap: () => _importBackup(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.calendar_month_outlined),
                      title: const Text('导出 .ics 日历文件'),
                      subtitle: const Text('可导入系统日历 / Google Calendar / 飞书日历'),
                      onTap: () => _exportIcs(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.bug_report_outlined),
                  title: const Text('网络与解析诊断日志'),
                  subtitle: Text('已记录 ${loginVm.log.entries.length} 条脱敏事件'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const DiagnosticPage(),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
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
      final parsed = await controller.scheduleViewModel.importFromXlsBytes(
        bytes,
        fileName: file.name,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('导入成功：共 ${parsed.courses.length} 个课程时段')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('导入失败: $e')),
        );
      }
    }
  }

  Future<void> _exportBackup(BuildContext context) async {
    final controller = AppScope.of(context);
    try {
      final payload = BackupPayload(
        schemaVersion: BackupService.currentSchemaVersion,
        exportedAt: DateTime.now(),
        schedule: controller.scheduleViewModel.schedule,
        customCourses: controller.scheduleViewModel.customCourses,
        adjustments: controller.scheduleViewModel.adjustments,
        scores: controller.scoresViewModel.baseScores,
        exams: controller.examsViewModel.allExams,
        settings: controller.settingsViewModel.settings,
      );
      final bytes = BackupService.encodeBackupBytes(payload);
      final savedUri = await FilePicker.saveFile(
        fileName:
            'jjyy_schedule_backup_${DateTime.now().millisecondsSinceEpoch}.jjyybackup',
        bytes: bytes,
        mimeType: 'application/json',
        dialogTitle: '导出 JJYY课表 备份',
      );
      if (savedUri != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('备份文件已保存')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('导出备份失败: $e')),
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
      final payload = BackupService.decodeBackupBytes(bytes);
      await controller.scheduleViewModel.replaceAll(
        schedule: payload.schedule,
        customCourses: payload.customCourses,
        adjustments: payload.adjustments,
      );
      await controller.scoresViewModel.setScores(payload.scores);
      await controller.examsViewModel.replaceAll(
        synced: payload.exams.where((e) => !e.isCustom).toList(),
        custom: payload.exams.where((e) => e.isCustom).toList(),
      );
      await controller.settingsViewModel.update(payload.settings);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已从备份恢复所有数据')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('恢复备份失败: $e')),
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
        totalWeeks: settings.totalWeeks,
      );
      final savedUri = await FilePicker.saveFile(
        fileName: 'njust_schedule.ics',
        bytes: Uint8List.fromList(utf8.encode(ics)),
        mimeType: 'text/calendar',
        dialogTitle: '导出 ICS 日历',
      );
      if (savedUri != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ICS 日历文件已保存')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('导出 ICS 失败: $e')),
        );
      }
    }
  }
}
