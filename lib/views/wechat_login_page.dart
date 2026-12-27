import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../services/njust_session.dart';
import '../services/pending_qr_login.dart';
import '../services/relay_client.dart';
import '../widgets/app_about_dialog.dart';
import '../widgets/donate_action_button.dart';
import '../widgets/peer_qr_sheet.dart';

enum _Stage { loading, waiting, scanned, signingIn, expired, failed }

/// Signs in through the school's own WeChat login. Pops `true` once signed in.
class WechatLoginPage extends StatefulWidget {
  const WechatLoginPage({
    super.key,
    this.syncSchedule = true,
    this.syncScores = true,
    this.syncExams = true,
    this.resumed,
    this.keepPending = isWebRelay,
  });

  final bool syncSchedule;
  final bool syncScores;
  final bool syncExams;

  /// A login that was waiting when the page was reloaded.
  final PendingQrLogin? resumed;

  /// Whether to store the login while waiting, to survive a reload.
  final bool keepPending;

  @override
  State<WechatLoginPage> createState() => _WechatLoginPageState();
}

class _WechatLoginPageState extends State<WechatLoginPage>
    with WidgetsBindingObserver {
  static const _pollInterval = Duration(seconds: 2);

  _Stage _stage = _Stage.loading;
  NjustSession? _session;
  QrLoginRequest? _request;
  String? _error;
  Timer? _timer;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _start(resumed: widget.resumed);
    });
  }

  @override
  void dispose() {
    _stopWaiting();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back from WeChat: do not wait for the next tick.
    if (state == AppLifecycleState.resumed) _check();
  }

  void _stopWaiting() {
    _timer?.cancel();
    unawaited(PendingQrLogin.clear());
  }

  Future<void> _start({PendingQrLogin? resumed}) async {
    if (!mounted) return;
    setState(() {
      _stage = _Stage.loading;
      _error = null;
    });
    final session = await AppScope.of(context)
        .loginViewModel
        .createQrSession(resumed: resumed?.request);
    if (!mounted) return;
    try {
      if (resumed != null) {
        session.cookieJar.loadFromJsonString(resumed.cookies);
      }
      final request = resumed?.request ?? await session.startQrLogin();
      if (!mounted) return;
      if (widget.keepPending) {
        await PendingQrLogin(
          request: request,
          cookies: session.cookieJar.toJsonString(),
        ).save();
        if (!mounted) return _stopWaiting();
      }
      setState(() {
        _session = session;
        _request = request;
        _stage = _Stage.waiting;
      });
      _timer = Timer.periodic(_pollInterval, (_) => _check());
    } catch (e) {
      session.log.warn('IDS', '获取微信登录链接失败: $e');
      _fail(e is IdsLoginException ? e.message : null);
    }
  }

  void _fail(String? message) {
    _stopWaiting();
    if (!mounted) return;
    setState(() {
      _stage = _Stage.failed;
      _error = message ?? context.l10n.wechatLoginNetworkError;
    });
  }

  Future<void> _check() async {
    final session = _session;
    final request = _request;
    final polling = _stage == _Stage.waiting || _stage == _Stage.scanned;
    if (_checking || !polling || session == null || request == null) return;
    _checking = true;
    try {
      final status = await session.checkQrLogin(request);
      if (!mounted) return;
      switch (status) {
        case QrLoginStatus.waiting:
          break;
        case QrLoginStatus.scanned:
          setState(() => _stage = _Stage.scanned);
        case QrLoginStatus.expired:
          _stopWaiting();
          setState(() => _stage = _Stage.expired);
        case QrLoginStatus.confirmed:
          _stopWaiting();
          setState(() => _stage = _Stage.signingIn);
          await _finish(session, request);
      }
    } catch (e) {
      // The network often drops while switching apps; the next tick retries.
      session.log.warn('IDS', '查询微信登录状态失败: $e');
    } finally {
      _checking = false;
    }
  }

  Future<void> _finish(NjustSession session, QrLoginRequest request) async {
    final loginVm = AppScope.of(context).loginViewModel;
    try {
      final studentId =
          await session.completeQrLogin(request) ?? await _askStudentId();
      if (!mounted) return;
      if (studentId == null) return _fail(context.l10n.wechatLoginIdRequired);
      final ok = await loginVm.loginAndSyncAll(
        studentId: studentId,
        password: '',
        syncSchedule: widget.syncSchedule,
        syncScores: widget.syncScores,
        syncExams: widget.syncExams,
        signedInSession: session,
      );
      if (!mounted) return;
      if (ok) {
        Navigator.pop(context, true);
      } else {
        _fail(loginVm.errorMessage);
      }
    } catch (e) {
      loginVm.doubtRoute(e);
      session.log.error('IDS', '微信登录失败: $e');
      _fail(e is IdsLoginException ? e.message : null);
    }
  }

  Future<String?> _askStudentId() async {
    if (!mounted) return null;
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _StudentIdDialog(),
    );
  }

  Future<void> _copyLink({required String message}) async {
    await Clipboard.setData(ClipboardData(text: '${_request!.link}'));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _sendToWechat() async {
    final notOpened = context.l10n.wechatLoginNotOpened;
    final opened = await AppScope.of(context)
        .systemIntegrationService
        .shareLinkToWechat('${_request!.link}');
    if (!opened && mounted) await _copyLink(message: notOpened);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.wechatLoginTitle),
        actions: const [
          DonateActionButton(),
          AppAboutActionButton(key: ValueKey('about_action_wechat_login')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: switch (_stage) {
          _Stage.loading => _progress(l10n.wechatLoginLoading),
          _Stage.signingIn => _progress(l10n.wechatLoginSigningIn),
          _Stage.expired => _retry(l10n.wechatLoginExpired),
          _Stage.failed => _retry(_error ?? l10n.wechatLoginNetworkError),
          _Stage.waiting || _Stage.scanned => _guide(l10n),
        },
      ),
    );
  }

  List<Widget> _progress(String text) => [
        const SizedBox(height: 80),
        const Center(child: CircularProgressIndicator()),
        const SizedBox(height: 20),
        Text(text, textAlign: TextAlign.center),
      ];

  List<Widget> _retry(String text) => [
        const SizedBox(height: 60),
        Text(text, textAlign: TextAlign.center),
        const SizedBox(height: 20),
        Center(
          child: FilledButton.icon(
            key: const ValueKey('wechat_login_retry'),
            onPressed: () => _start(),
            icon: const Icon(Icons.refresh_rounded),
            label: Text(context.l10n.wechatLoginRetry),
          ),
        ),
      ];

  List<Widget> _guide(AppLocalizations l10n) {
    final theme = Theme.of(context);
    final steps = [
      isWebRelay ? l10n.wechatLoginStep1Share : l10n.wechatLoginStep1,
      l10n.wechatLoginStep2,
      l10n.wechatLoginStep3,
    ];
    return [
      for (final (index, step) in steps.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text('${index + 1}. $step', style: theme.textTheme.bodyLarge),
        ),
      const SizedBox(height: 10),
      FilledButton.icon(
        key: const ValueKey('wechat_login_send'),
        onPressed: _sendToWechat,
        icon: const Icon(Icons.wechat),
        label: Text(l10n.wechatLoginSend),
      ),
      const SizedBox(height: 6),
      TextButton(
        onPressed: () => _copyLink(message: l10n.wechatLoginCopied),
        child: Text(l10n.wechatLoginCopy),
      ),
      const SizedBox(height: 6),
      Text(
        _stage == _Stage.scanned
            ? l10n.wechatLoginScanned
            : l10n.wechatLoginWaiting,
        textAlign: TextAlign.center,
        style: TextStyle(color: theme.colorScheme.primary),
      ),
      const Divider(height: 36),
      Text(l10n.wechatLoginScanHint, textAlign: TextAlign.center),
      const SizedBox(height: 12),
      Center(
        child: QrMatrixWidget(
          key: const ValueKey('wechat_login_qr'),
          data: '${_request!.link}',
          size: 200,
        ),
      ),
      const SizedBox(height: 16),
      Text(
        l10n.wechatLoginNote,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall,
      ),
    ];
  }
}

class _StudentIdDialog extends StatefulWidget {
  const _StudentIdDialog();

  @override
  State<_StudentIdDialog> createState() => _StudentIdDialogState();
}

class _StudentIdDialogState extends State<_StudentIdDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final id = _ctrl.text.trim();
    return AlertDialog(
      title: Text(context.l10n.wechatLoginIdTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(context.l10n.wechatLoginIdHint),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('wechat_login_student_id'),
            controller: _ctrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: context.l10n.login6,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.login32),
        ),
        FilledButton(
          key: const ValueKey('wechat_login_id_ok'),
          onPressed: id.isEmpty ? null : () => Navigator.pop(context, id),
          child: Text(context.l10n.wechatLoginIdOk),
        ),
      ],
    );
  }
}
