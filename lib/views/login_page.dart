import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../models/account_type.dart';
import '../viewmodels/settings_view_model.dart';
import '../widgets/app_about_dialog.dart';
import '../widgets/app_brand_icon.dart';
import '../l10n/l10n.dart';
import '../services/pending_qr_login.dart';
import '../services/relay_client.dart';
import '../widgets/donate_action_button.dart';
import 'web_import_page.dart';
import 'wechat_login_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.isGate = true});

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
  Timer? _proxySaveDebounce;

  bool _syncSchedule = true;
  bool _syncScores = true;
  bool _syncExams = true;
  // On by default when rememberPassword is on: background sync (new
  // scores/exams notifications) needs credentials in the Keystore vault.
  bool _savePasswordForBgSync = true;
  bool _obscurePassword = true;
  bool _initializedFields = false;
  bool _didInitDeps = false;
  String _loadedSavedStudentId = '';
  String _loadedSavedPassword = '';

  SettingsViewModel? _settingsVm;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _settingsVm = scope.settingsViewModel;
    if (!_didInitDeps) {
      _didInitDeps = true;
      _savePasswordForBgSync = widget.isGate
          ? scope.settingsViewModel.settings.rememberPassword
          : scope.systemIntegrationService.reminderSettings.backgroundSyncEnabled;
      _loadSavedCredentials();
      _resumeWechatLogin();
    }
  }

  Future<void> _loadSavedCredentials() async {
    final loginVm = AppScope.of(context).loginViewModel;
    final saved = await loginVm.loadSavedCredentials();
    if (!mounted || saved == null) return;
    setState(() {
      _loadedSavedStudentId = saved.studentId;
      _loadedSavedPassword = saved.password;
      if (_studentIdCtrl.text.trim().isEmpty ||
          _studentIdCtrl.text.trim() == loginVm.lastStudentId) {
        _studentIdCtrl.text = saved.studentId;
      }
      if (_passwordCtrl.text.isEmpty &&
          _studentIdCtrl.text.trim() == saved.studentId) {
        _passwordCtrl.text = saved.password;
      }
    });
  }

  void _saveProxy(String value) {
    final settingsVm = _settingsVm;
    if (settingsVm == null) return;
    final trimmed = value.trim();
    if (settingsVm.settings.proxyBaseUrl == trimmed) return;
    settingsVm.update(settingsVm.settings.copyWith(proxyBaseUrl: trimmed));
  }

  Future<void> _flushProxy() async {
    _proxySaveDebounce?.cancel();
    _proxySaveDebounce = null;
    final settingsVm = _settingsVm;
    if (settingsVm == null) return;
    final trimmed = _proxyCtrl.text.trim();
    if (settingsVm.settings.proxyBaseUrl == trimmed) return;
    await settingsVm.update(
      settingsVm.settings.copyWith(proxyBaseUrl: trimmed),
    );
  }

  @override
  void dispose() {
    // Flush a pending proxy edit instead of dropping it.
    if (_proxySaveDebounce?.isActive ?? false) {
      _proxySaveDebounce!.cancel();
      _saveProxy(_proxyCtrl.text);
    }
    _studentIdCtrl.dispose();
    _passwordCtrl.dispose();
    _captchaCtrl.dispose();
    _proxyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (isImportOnlyWeb) return WebImportPage(isGate: widget.isGate);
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
          DonateActionButton(),
          AppAboutActionButton(key: ValueKey('about_action_login')),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([loginVm, settingsVm]),
        builder: (context, _) {
          final settings = settingsVm.settings;
          final hasReadySavedLogin = settings.rememberPassword &&
              _loadedSavedPassword.isNotEmpty &&
              _studentIdCtrl.text.trim() == _loadedSavedStudentId &&
              _passwordCtrl.text == _loadedSavedPassword;
          return ListView(
            padding: EdgeInsets.all(16),
            children: [
              if (widget.isGate) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const AppBrandIcon(size: 46, borderRadius: 13),
                      const SizedBox(width: 12),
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
                const SizedBox(height: 10),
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
              const SizedBox(height: 12),
              TextField(
                controller: _studentIdCtrl,
                decoration: InputDecoration(
                  labelText: context.l10n.login6,
                  prefixIcon: Icon(Icons.badge_outlined),
                  border: OutlineInputBorder(),
                ),
                onChanged: (v) {
                  if (_loadedSavedPassword.isEmpty) return;
                  final trimmed = v.trim();
                  if (trimmed != _loadedSavedStudentId &&
                      _passwordCtrl.text == _loadedSavedPassword) {
                    _passwordCtrl.clear();
                  } else if (trimmed == _loadedSavedStudentId &&
                      _passwordCtrl.text.isEmpty &&
                      (_settingsVm?.settings.rememberPassword ?? false)) {
                    _passwordCtrl.text = _loadedSavedPassword;
                  }
                  setState(() {});
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passwordCtrl,
                obscureText: _obscurePassword,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: isWebRelay ? context.l10n.relayPassword : context.l10n.login7,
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
              const SizedBox(height: 8),
              if (isWebRelay)
                Text(
                  context.l10n.webRelayNotice,
                  style: Theme.of(context).textTheme.bodySmall,
                )
              else ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  visualDensity: const VisualDensity(vertical: -3),
                  title: Text(context.l10n.login12),
                  subtitle: Text(context.l10n.login13),
                  value: settings.useWebVpn,
                  onChanged: (v) {
                    settingsVm.update(settings.copyWith(useWebVpn: v));
                  },
                ),
                CheckboxListTile(
                  key: const ValueKey('remember_password_checkbox'),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  visualDensity: const VisualDensity(vertical: -3),
                  value: settings.rememberPassword,
                  onChanged: (v) async {
                    final next = v ?? false;
                    await settingsVm.update(
                      settings.copyWith(rememberPassword: next),
                    );
                    if (!mounted) return;
                    if (!next) {
                      setState(() {
                        _savePasswordForBgSync = false;
                        if (_passwordCtrl.text == _loadedSavedPassword) {
                          _passwordCtrl.clear();
                        }
                        _loadedSavedPassword = '';
                      });
                      await loginVm.clearSavedCredentials();
                    }
                  },
                  title: Text(context.l10n.loginRememberPassword),
                  subtitle: Text(
                    context.l10n.loginRememberPasswordHint,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                CheckboxListTile(
                  key: const ValueKey('bg_sync_checkbox'),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  visualDensity: const VisualDensity(vertical: -3),
                  value: settings.rememberPassword && _savePasswordForBgSync,
                  onChanged: (v) async {
                    final next = v ?? false;
                    if (next && !settings.rememberPassword) {
                      await settingsVm.update(
                        settings.copyWith(rememberPassword: true),
                      );
                      if (!mounted) return;
                    }
                    setState(() => _savePasswordForBgSync = next);
                  },
                  title: Text(context.l10n.login14),
                  subtitle: Text(
                    context.l10n.login15,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ],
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
                key: const ValueKey('login_submit_btn'),
                onPressed: loginVm.isBusy
                    ? null
                    : () async {
                        await _flushProxy();
                        if (!mounted) return;
                        final remember = settingsVm.settings.rememberPassword;
                        final enableBgSync =
                            remember && _savePasswordForBgSync;
                        final trimmedId = _studentIdCtrl.text.trim();
                        final enteredPassword = _passwordCtrl.text;
                        final reusingVerifiedSaved =
                            _loadedSavedPassword.isNotEmpty &&
                            trimmedId == _loadedSavedStudentId &&
                            enteredPassword == _loadedSavedPassword;
                        final ok = await loginVm.loginAndSyncAll(
                          studentId: _studentIdCtrl.text,
                          password: _passwordCtrl.text,
                          captcha: _captchaCtrl.text,
                          syncSchedule: _syncSchedule,
                          syncScores: _syncScores,
                          syncExams: _syncExams,
                          forceIdsLogin: !widget.isGate,
                          // Saving a new password requires CAS to have
                          // actually checked it.
                          verifyCredentials: remember && !reusingVerifiedSaved,
                          reuseSession: !widget.isGate && reusingVerifiedSaved,
                        );
                        var passwordNotSaved = false;
                        if (ok) {
                          final sys = controller.systemIntegrationService;
                          if (remember &&
                              trimmedId.isNotEmpty &&
                              enteredPassword.isNotEmpty) {
                            if (loginVm.lastLoginVerifiedCredentials ||
                                reusingVerifiedSaved) {
                              await sys.saveVaultSecret(
                                'ids_student_id',
                                trimmedId,
                              );
                              await sys.saveVaultSecret(
                                'ids_password',
                                enteredPassword,
                              );
                              _loadedSavedStudentId = trimmedId;
                              _loadedSavedPassword = enteredPassword;
                              await sys.updateReminderSettings(
                                sys.reminderSettings.copyWith(
                                  backgroundSyncEnabled: enableBgSync,
                                ),
                              );
                            } else {
                              passwordNotSaved = true;
                            }
                          } else if (!remember) {
                            await loginVm.clearSavedCredentials();
                          }
                        }
                        if (ok && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                passwordNotSaved
                                    ? context.l10n.loginPasswordNotVerified
                                    : loginVm.statusMessage,
                              ),
                            ),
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
                    : Icon(
                        hasReadySavedLogin
                            ? Icons.flash_on_rounded
                            : Icons.login_rounded,
                      ),
                label: Text(
                  loginVm.isBusy
                      ? context.l10n.login19
                      : hasReadySavedLogin
                          ? (widget.isGate
                              ? context.l10n.loginDirectSignIn
                              : context.l10n.loginDirectResync)
                          : (widget.isGate
                              ? context.l10n.login20
                              : context.l10n.login21),
                ),
              ),
              if (loginVm.accountType == AccountType.undergraduate) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  key: const ValueKey('wechat_login_btn'),
                  onPressed: loginVm.isBusy ? null : _loginWithWechat,
                  icon: const Icon(Icons.wechat),
                  label: Text(context.l10n.wechatLoginEntry),
                ),
              ],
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
                          await _flushProxy();
                          if (!mounted) return;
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
              if (!isWebRelay)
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
                      // Saving rewrites settings and rebuilds every listener, so
                      // wait until typing pauses instead of saving per keystroke.
                      onChanged: (v) {
                        _proxySaveDebounce?.cancel();
                        _proxySaveDebounce = Timer(
                          const Duration(milliseconds: 600),
                          () => _saveProxy(v),
                        );
                      },
                      onSubmitted: (v) {
                        _proxySaveDebounce?.cancel();
                        _saveProxy(v);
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

  Future<void> _resumeWechatLogin() async {
    final pending = await PendingQrLogin.load();
    if (pending != null && mounted) await _loginWithWechat(resumed: pending);
  }

  Future<void> _loginWithWechat({PendingQrLogin? resumed}) async {
    final loginVm = AppScope.of(context).loginViewModel;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await _flushProxy();
    if (!mounted) return;
    final ok = await navigator.push<bool>(
      MaterialPageRoute(
        builder: (_) => WechatLoginPage(
          syncSchedule: _syncSchedule,
          syncScores: _syncScores,
          syncExams: _syncExams,
          resumed: resumed,
        ),
      ),
    );
    if (ok != true) return;
    messenger.showSnackBar(SnackBar(content: Text(loginVm.statusMessage)));
    if (!widget.isGate && mounted) navigator.pop();
  }

  Future<void> _promptCookieImport(BuildContext context) async {
    final loginVm = AppScope.of(context).loginViewModel;
    final raw = await showDialog<String>(
      context: context,
      builder: (_) => const _CookieImportDialog(),
    );
    if (raw != null && raw.isNotEmpty) {
      await loginVm.importRawCookies(raw);
    }
  }

  Future<void> _promptHtmlImport(BuildContext context) async {
    final controller = AppScope.of(context);
    final submitted = await showDialog<({String target, String raw})>(
      context: context,
      builder: (_) => const _HtmlImportDialog(),
    );
    if (submitted == null || submitted.raw.trim().isEmpty) return;
    final target = submitted.target;
    final raw = submitted.raw;

    try {
      if (target == 'schedule') {
        final settings = controller.settingsViewModel.settings;
        final r = await controller.scheduleViewModel.importFromHtml(
          raw,
          overrideStart: settings.semesterStartDate,
          totalWeeks: settings.totalWeeks,
        );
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

class _CookieImportDialog extends StatefulWidget {
  const _CookieImportDialog();

  @override
  State<_CookieImportDialog> createState() => _CookieImportDialogState();
}

class _CookieImportDialogState extends State<_CookieImportDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.login31),
      content: TextField(
        controller: _ctrl,
        maxLines: 3,
        decoration: const InputDecoration(
          hintText: 'JSESSIONID=...; route=...',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.login32),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _ctrl.text.trim()),
          child: Text(context.l10n.login33),
        ),
      ],
    );
  }
}

class _HtmlImportDialog extends StatefulWidget {
  const _HtmlImportDialog();

  @override
  State<_HtmlImportDialog> createState() => _HtmlImportDialogState();
}

class _HtmlImportDialogState extends State<_HtmlImportDialog> {
  final _ctrl = TextEditingController();
  String _target = 'schedule';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.login34),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _target,
            items: [
              DropdownMenuItem(value: 'schedule', child: Text(context.l10n.login35)),
              DropdownMenuItem(value: 'scores', child: Text(context.l10n.login36)),
              DropdownMenuItem(value: 'cet', child: Text(context.l10n.login37)),
              DropdownMenuItem(value: 'exams', child: Text(context.l10n.login38)),
            ],
            onChanged: (v) => setState(() => _target = v ?? 'schedule'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _ctrl,
            maxLines: 5,
            decoration: InputDecoration(
              hintText: context.l10n.login39,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.login40),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, (target: _target, raw: _ctrl.text)),
          child: Text(context.l10n.login41),
        ),
      ],
    );
  }
}
