import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../models/account_type.dart';
import 'diagnostic_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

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

    if (!_initializedFields) {
      _studentIdCtrl.text = loginVm.lastStudentId;
      _proxyCtrl.text = settingsVm.settings.proxyBaseUrl;
      _initializedFields = true;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('教务账号同步'),
        actions: [
          IconButton(
            tooltip: '诊断日志',
            icon: const Icon(Icons.bug_report_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const DiagnosticPage(),
                ),
              );
            },
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([loginVm, settingsVm]),
        builder: (context, _) {
          final settings = settingsVm.settings;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SegmentedButton<AccountType>(
                segments: const [
                  ButtonSegment(
                    value: AccountType.undergraduate,
                    label: Text('本科教务'),
                  ),
                  ButtonSegment(
                    value: AccountType.graduate,
                    label: Text('研究生'),
                  ),
                  ButtonSegment(
                    value: AccountType.demo,
                    label: Text('演示模式'),
                  ),
                ],
                selected: {loginVm.accountType},
                onSelectionChanged: (s) => loginVm.setAccountType(s.first),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _studentIdCtrl,
                decoration: const InputDecoration(
                  labelText: '学号 (统一身份认证)',
                  prefixIcon: Icon(Icons.badge_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passwordCtrl,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: '密码（仅本地 AES 加密提交至学校服务器）',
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
                        child: Image.memory(
                          loginVm.captchaBytes!,
                          height: 44,
                        ),
                      )
                    else
                      TextButton(
                        onPressed: loginVm.refreshCaptcha,
                        child: const Text('获取验证码'),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _captchaCtrl,
                        decoration: const InputDecoration(
                          labelText: '图形验证码',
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
                title: const Text('校外使用 WebVPN 访问'),
                subtitle: const Text('通过 webvpn.njust.edu.cn (AES-CFB) 接入'),
                value: settings.useWebVpn,
                onChanged: (v) {
                  settingsVm.update(settings.copyWith(useWebVpn: v));
                },
              ),
              TextField(
                controller: _proxyCtrl,
                decoration: const InputDecoration(
                  labelText: '可选反代地址（留空则直连学校服务）',
                  hintText: 'https://...',
                  border: OutlineInputBorder(),
                ),
                onChanged: (v) {
                  settingsVm.update(settings.copyWith(proxyBaseUrl: v.trim()));
                },
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: const Text('课表'),
                    selected: _syncSchedule,
                    onSelected: (v) => setState(() => _syncSchedule = v),
                  ),
                  FilterChip(
                    label: const Text('成绩'),
                    selected: _syncScores,
                    onSelected: (v) => setState(() => _syncScores = v),
                  ),
                  FilterChip(
                    label: const Text('考试'),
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
                        );
                        if (ok && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(loginVm.statusMessage)),
                          );
                          Navigator.pop(context);
                        }
                      },
                icon: loginVm.isBusy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync_rounded),
                label: Text(loginVm.isBusy ? '同步中...' : '登录并同步教务数据'),
              ),
              if (loginVm.hasSessionCookies) ...[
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
                  child: const Text('复用已有 Cookie 直接刷新'),
                ),
              ],
              if (loginVm.statusMessage.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  loginVm.statusMessage,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
              if (loginVm.errorMessage != null) ...[
                const SizedBox(height: 8),
                Card(
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      loginVm.errorMessage!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ),
              ],
              const Divider(height: 32),
              Text(
                '联调辅助（Cookie / HTML 离线导入）',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.cookie_outlined, size: 18),
                    label: const Text('导入抓包 Cookie'),
                    onPressed: () => _promptCookieImport(context),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.code_rounded, size: 18),
                    label: const Text('粘贴教务 HTML 联调'),
                    onPressed: () => _promptHtmlImport(context),
                  ),
                  if (loginVm.hasSessionCookies)
                    TextButton(
                      onPressed: loginVm.clearSession,
                      child: const Text('清除 Cookie'),
                    ),
                ],
              ),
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
        title: const Text('导入抓包 Cookie'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'JSESSIONID=...; route=...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('导入'),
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
          title: const Text('粘贴教务页面 HTML'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: target,
                items: const [
                  DropdownMenuItem(value: 'schedule', child: Text('课表 (xskb_list.do)')),
                  DropdownMenuItem(value: 'scores', child: Text('成绩 (cjcx_list)')),
                  DropdownMenuItem(value: 'exams', child: Text('考试 (xsksap_list)')),
                ],
                onChanged: (v) => setState(() => target = v ?? 'schedule'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: ctrl,
                maxLines: 5,
                decoration: const InputDecoration(
                  hintText: '粘贴完整 HTML 源码...',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text),
              child: const Text('解析导入'),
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
            SnackBar(content: Text('已解析课表 ${r.courses.length} 个时段')),
          );
        }
      } else if (target == 'scores') {
        final r = await controller.scoresViewModel.importFromHtml(raw);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('已解析成绩 ${r.length} 条')),
          );
        }
      } else {
        final r = await controller.examsViewModel.importFromHtml(raw);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('已解析考试 ${r.length} 场')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('解析失败: $e')),
        );
      }
    }
  }
}
