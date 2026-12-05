import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../models/account_type.dart';
import '../widgets/app_about_dialog.dart';
import '../l10n/l10n.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.isGate = false});

  /// True when displayed as the mandatory startup authentication gate.
  final bool isGate;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _studentIdCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _captchaCtrl = TextEditingController();
  final _proxyCtrl = TextEditingController();

  bool _syncSchedule = true;
  bool _syncScores = true;
  bool _syncExams = true;
  // On by default: background sync (new scores/exams notifications) needs
  // the credentials kept in the Keystore vault. Users can still untick it.
  bool _savePasswordForBgSync = true;
  bool _obscurePassword = true;
  bool _initializedFields = false;

  @override
  void dispose() {
    _studentIdCtrl.dispose();
    _passwordCtrl.dispose();
    _captchaCtrl.dispose();
    _proxyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final loginVm = controller.loginViewModel;
    final settingsVm = controller.settingsViewModel;
    final scheme = Theme.of(context).colorScheme;

    if (!_initializedFields) {
      _studentIdCtrl.text = loginVm.lastStudentId;
      _proxyCtrl.text = settingsVm.settings.proxyBaseUrl;
      _initializedFields = true;
    }

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.isGate,
        title: Text(widget.isGate ? context.l10n.login0 : context.l10n.login1),
        actions: [
          AppAboutActionButton(key: ValueKey('about_action_login')),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([loginVm, settingsVm]),
        builder: (context, _) {
          final settings = settingsVm.settings;
          return ListView(
            padding: EdgeInsets.all(16),
            children: [
              if (widget.isGate) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.school_rounded,
                        size: 36,
                        color: scheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.l10n.login2,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: scheme.onPrimaryContainer,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              context.l10n.login3,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: scheme.onPrimaryContainer
                                        .withValues(alpha: 0.85),
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 16),
              ],
              SegmentedButton<AccountType>(
                segments: [
                  ButtonSegment(
                    value: AccountType.undergraduate,
                    label: Text(context.l10n.login4),
                  ),
                  ButtonSegment(
                    value: AccountType.graduate,
                    label: Text(context.l10n.login5),
                  ),
                ],
                selected: {loginVm.accountType},
                onSelectionChanged: (s) => loginVm.setAccountType(s.first),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _studentIdCtrl,
                decoration: InputDecoration(
                  labelText: context.l10n.login6,
                  prefixIcon: Icon(Icons.badge_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passwordCtrl,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: context.l10n.login7,
                  prefixIcon: const Icon(Icons.lock_outline),
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
              ),
              if (loginVm.needsCaptcha) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (loginVm.captchaBytes != null)
                      GestureDetector(
                        onTap: loginVm.refreshCaptcha,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.memory(
                              loginVm.captchaBytes!,
                              height: 44,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              context.l10n.login8,
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      )
                    else
                      TextButton(
                        onPressed: loginVm.refreshCaptcha,
                        child: Text(context.l10n.login9),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _captchaCtrl,
                        decoration: InputDecoration(
                          labelText: context.l10n.login10,
                          helperText: context.l10n.login11,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.l10n.login12),
                subtitle: Text(context.l10n.login13),
                value: settings.useWebVpn,
                onChanged: (v) {
                  settingsVm.update(settings.copyWith(useWebVpn: v));
                },
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                value: _savePasswordForBgSync,
                onChanged: (v) =>
                    setState(() => _savePasswordForBgSync = v ?? false),
                title: Text(context.l10n.login14),
                subtitle: Text(
                  context.l10n.login15,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: Text(context.l10n.login16),
                    selected: _syncSchedule,
                    onSelected: (v) => setState(() => _syncSchedule = v),
                  ),
                  FilterChip(
                    label: Text(context.l10n.login17),
                    selected: _syncScores,
                    onSelected: (v) => setState(() => _syncScores = v),
                  ),
                  FilterChip(
                    label: Text(context.l10n.login18),
                    selected: _syncExams,
                    onSelected: (v) => setState(() => _syncExams = v),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: loginVm.isBusy
                    ? null
                    : () async {
                        final ok = await loginVm.loginAndSyncAll(
                          studentId: _studentIdCtrl.text,
                          password: _passwordCtrl.text,
                          captcha: _captchaCtrl.text,
                          syncSchedule: _syncSchedule,
                          syncScores: _syncScores,
                          syncExams: _syncExams,
                          forceIdsLogin: !widget.isGate,
                        );
                        if (ok) {
                          final sys = controller.systemIntegrationService;
                          if (_savePasswordForBgSync &&
                              _studentIdCtrl.text.trim().isNotEmpty &&
                              _passwordCtrl.text.isNotEmpty) {
                            await sys.saveVaultSecret(
                              'ids_student_id',
                              _studentIdCtrl.text.trim(),
                            );
                            await sys.saveVaultSecret(
                              'ids_password',
                              _passwordCtrl.text,
                            );
                            await sys.updateReminderSettings(
                              sys.reminderSettings.copyWith(
                                backgroundSyncEnabled: true,
                              ),
                            );
                          } else if (!_savePasswordForBgSync) {
                            await sys.deleteVaultSecret('ids_student_id');
                            await sys.deleteVaultSecret('ids_password');
                          }
                        }
                        if (ok && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(loginVm.statusMessage)),
                          );
                          if (!widget.isGate) {
                            Navigator.pop(context);
                          }
                        } else if (!ok && loginVm.needsCaptcha) {
                          _captchaCtrl.clear();
                        }
                      },
                icon: loginVm.isBusy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.login_rounded),
                label: Text(
                  loginVm.isBusy
                      ? context.l10n.login19
                      : (widget.isGate ? context.l10n.login20 : context.l10n.login21),
                ),
              ),
              if (widget.isGate) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  key: const ValueKey('enter_demo_mode_btn'),
                  onPressed: loginVm.isBusy
                      ? null
                      : () async {
                          await loginVm.enterDemoMode();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(context.l10n.login22),
                              ),
                            );
                          }
                        },
                  icon: const Icon(Icons.explore_outlined),
                  label: Text(context.l10n.login23),
                ),
              ],
              if (!widget.isGate && loginVm.hasSessionCookies) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: loginVm.isBusy
                      ? null
                      : () async {
                          final ok = await loginVm.syncWithExistingSession(
                            syncSchedule: _syncSchedule,
                            syncScores: _syncScores,
                            syncExams: _syncExams,
                          );
                          if (ok && context.mounted) {
                            Navigator.pop(context);
                          }
                        },
                  child: Text(context.l10n.login24),
                ),
              ],
              if (loginVm.statusMessage.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  loginVm.statusMessage,
                  style: TextStyle(color: scheme.primary),
                ),
              ],
              if (loginVm.errorMessage != null) ...[
                const SizedBox(height: 8),
                Card(
                  color: scheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      loginVm.errorMessage!,
                      style: TextStyle(color: scheme.onErrorContainer),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(context.l10n.login25),
                children: [
                  const SizedBox(height: 6),
                  TextField(
                    controller: _proxyCtrl,
                    decoration: InputDecoration(
                      labelText: context.l10n.login26,
                      hintText: 'https://...',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (v) {
                      settingsVm.update(
                        settings.copyWith(proxyBaseUrl: v.trim()),
                      );
                    },
                  ),
                ],
              ),
              if (!widget.isGate) ...[
                const Divider(height: 24),
                Text(
                  context.l10n.login27,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.cookie_outlined, size: 18),
                      label: Text(context.l10n.login28),
                      onPressed: () => _promptCookieImport(context),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.code_rounded, size: 18),
                      label: Text(context.l10n.login29),
                      onPressed: () => _promptHtmlImport(context),
                    ),
                    if (loginVm.hasSessionCookies)
                      TextButton(
                        onPressed: loginVm.clearSession,
                        child: Text(context.l10n.login30),
                      ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _promptCookieImport(BuildContext context) async {
    final loginVm = AppScope.of(context).loginViewModel;
    final ctrl = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.login31),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'JSESSIONID=...; route=...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.l10n.login32),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: Text(context.l10n.login33),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (raw != null && raw.isNotEmpty) {
      await loginVm.importRawCookies(raw);
    }
  }

  Future<void> _promptHtmlImport(BuildContext context) async {
    final controller = AppScope.of(context);
    final ctrl = TextEditingController();
    var target = 'schedule';
    final raw = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(context.l10n.login34),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: target,
                items: [
                  DropdownMenuItem(value: 'schedule', child: Text(context.l10n.login35)),
                  DropdownMenuItem(value: 'scores', child: Text(context.l10n.login36)),
                  DropdownMenuItem(value: 'cet', child: Text(context.l10n.login37)),
                  DropdownMenuItem(value: 'exams', child: Text(context.l10n.login38)),
                ],
                onChanged: (v) => setState(() => target = v ?? 'schedule'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: ctrl,
                maxLines: 5,
                decoration: InputDecoration(
                  hintText: context.l10n.login39,
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.l10n.login40),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text),
              child: Text(context.l10n.login41),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    if (raw == null || raw.trim().isEmpty) return;

    try {
      if (target == 'schedule') {
        final r = await controller.scheduleViewModel.importFromHtml(raw);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.login42(r.courses.length))),
          );
        }
      } else if (target == 'scores') {
        final r = await controller.scoresViewModel.importFromHtml(raw);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.login43(r.length))),
          );
        }
      } else if (target == 'cet') {
        final r = await controller.scoresViewModel.importCetFromHtml(raw);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.login44(r.length))),
          );
        }
      } else {
        final r = await controller.examsViewModel.importFromHtml(raw);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.login45(r.length))),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.login46(e))),
        );
      }
    }
  }
}
