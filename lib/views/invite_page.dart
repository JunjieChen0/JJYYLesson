import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../services/relay_invite.dart';
import '../widgets/donate_action_button.dart';

enum _Step { email, mailCode }

/// Asks for a mailbox before the web relay can be used.
class InvitePage extends StatefulWidget {
  const InvitePage({super.key, required this.invite});

  final RelayInvite invite;

  @override
  State<InvitePage> createState() => _InvitePageState();
}

class _InvitePageState extends State<InvitePage> {
  final _emailCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  _Step _step = _Step.email;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final pendingEmail = widget.invite.pendingEmail;
    if (pendingEmail != null) {
      _emailCtrl.text = pendingEmail;
      _step = _Step.mailCode;
    }
    // A code can be disabled while another page covers this one.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    });
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  void _goTo(_Step step) {
    setState(() {
      _step = step;
      _error = null;
      _codeCtrl.clear();
    });
  }

  void _backToEmail() {
    widget.invite.cancelMailCode();
    _goTo(_Step.email);
  }

  Future<void> _submit() async {
    final input = _step == _Step.email ? _emailCtrl : _codeCtrl;
    if (_busy || input.text.trim().isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await _send();
    // On success the app replaces this page.
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  /// Submits the current step; returns what went wrong, or null.
  Future<String?> _send() async {
    final l10n = context.l10n;
    final invite = widget.invite;
    switch (_step) {
      case _Step.email:
        final result = await invite.requestMailCode(_emailCtrl.text);
        if (result == MailCodeResult.ok && mounted) _goTo(_Step.mailCode);
        return _mailError(l10n, result);
      case _Step.mailCode:
        return _mailError(l10n, await invite.verifyMailCode(_codeCtrl.text));
    }
  }

  String? _mailError(AppLocalizations l10n, MailCodeResult result) =>
      switch (result) {
        MailCodeResult.ok => null,
        MailCodeResult.badEmail => l10n.signUpBadEmail,
        MailCodeResult.closed => l10n.signUpClosed,
        MailCodeResult.tooMany => l10n.signUpTooMany,
        MailCodeResult.mailFailed => l10n.signUpMailFailed,
        MailCodeResult.wrongCode => l10n.signUpWrongCode,
        MailCodeResult.expired => l10n.signUpExpired,
        MailCodeResult.blocked => l10n.signUpBlocked,
        MailCodeResult.unreachable => l10n.inviteUnreachable,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isEmail = _step == _Step.email;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.signUpTitle),
        actions: const [DonateActionButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            isEmail
                ? l10n.signUpBody
                : l10n.signUpSent(_emailCtrl.text.trim()),
          ),
          const SizedBox(height: 16),
          _buildField(l10n),
          const SizedBox(height: 16),
          FilledButton(
            key: const ValueKey('invite_submit_btn'),
            onPressed: _busy ? null : _submit,
            child: Text(isEmail ? l10n.signUpSend : l10n.signUpVerify),
          ),
          if (!isEmail) ...[
            const SizedBox(height: 8),
            TextButton(
              key: const ValueKey('invite_back_btn'),
              onPressed: _busy ? null : _backToEmail,
              child: Text(l10n.signUpBack),
            ),
          ] else ...[
            const SizedBox(height: 16),
            Text(l10n.signUpTrial),
            const SizedBox(height: 12),
            Text(
              l10n.signUpPrivacy,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildField(AppLocalizations l10n) {
    final isEmail = _step == _Step.email;
    return TextField(
      // A new field per step, so the phone shows the matching keyboard.
      key: ValueKey('invite_${_step.name}_field'),
      controller: isEmail ? _emailCtrl : _codeCtrl,
      autocorrect: false,
      enableSuggestions: false,
      keyboardType:
          isEmail ? TextInputType.emailAddress : TextInputType.number,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _submit(),
      decoration: InputDecoration(
        labelText: isEmail ? l10n.signUpEmail : l10n.signUpCode,
        border: const OutlineInputBorder(),
        errorMaxLines: 3,
        errorText: _error,
      ),
    );
  }
}
