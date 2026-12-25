import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../widgets/donate_action_button.dart';
import '../services/crash_log.dart';
import '../services/diagnostic_log.dart' as diag;

class DiagnosticPage extends StatelessWidget {
  const DiagnosticPage({super.key});

  @override
  Widget build(BuildContext context) {
    final log = AppScope.of(context).diagnosticLog;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.diag0),
        actions: [
          IconButton(
            tooltip: context.l10n.diag1,
            icon: const Icon(Icons.copy_all_outlined),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: log.exportText()));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(context.l10n.diag2)),
                );
              }
            },
          ),
          IconButton(
            tooltip: context.l10n.diag3,
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () {
              log.clear();
              CrashLog.clear();
            },
          ),
          const DonateActionButton(),
        ],
      ),
      body: ListenableBuilder(
        listenable: log,
        builder: (context, _) {
          final entries = log.entries.reversed.toList();
          if (entries.isEmpty) {
            return Center(child: Text(context.l10n.diag4));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: entries.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, idx) {
              final e = entries[idx];
              final color = switch (e.level) {
                diag.DiagnosticLevel.error =>
                  Theme.of(context).colorScheme.error,
                diag.DiagnosticLevel.warn => Colors.orange,
                diag.DiagnosticLevel.info =>
                  Theme.of(context).colorScheme.primary,
              };
              return ListTile(
                dense: true,
                title: Text(
                  '[${e.category}] ${e.message}',
                  style: TextStyle(color: color, fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '${e.timestamp.toIso8601String()}'
                  '${e.detail != null ? '\n${e.detail}' : ''}',
                ),
              );
            },
          );
        },
      ),
    );
  }
}
