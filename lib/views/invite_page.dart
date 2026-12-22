import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../services/relay_invite.dart';

enum _Step { email, mailCode, invite }

/// Asks for a mailbox or an invite code before the web relay can be used.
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

  void _switchStep() {
    if (_step == _Step.mailCode) widget.invite.cancelMailCode();
    _goTo(_step == _Step.email ? _Step.invite : _Step.email);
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
      case _Step.invite:
        return switch (await invite.submit(_codeCtrl.text)) {
          InviteResult.accepted => null,
          InviteResult.rejected => l10n.inviteRejected,
          InviteResult.limited => l10n.inviteLimited,
          InviteResult.unreachable => l10n.inviteUnreachable,
        };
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
    final isInvite = _step == _Step.invite;
    return Scaffold(
      appBar: AppBar(
        title: Text(isInvite ? l10n.inviteTitle : l10n.signUpTitle),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(switch (_step) {
            _Step.email => l10n.signUpBody,
            _Step.mailCode => l10n.signUpSent(_emailCtrl.text.trim()),
            _Step.invite => l10n.inviteBody,
          }),
          const SizedBox(height: 16),
          _buildField(l10n),
          const SizedBox(height: 16),
          FilledButton(
            key: const ValueKey('invite_submit_btn'),
            onPressed: _busy ? null : _submit,
            child: Text(switch (_step) {
              _Step.email => l10n.signUpSend,
              _Step.mailCode => l10n.signUpVerify,
              _Step.invite => l10n.inviteSubmit,
            }),
          ),
          const SizedBox(height: 8),
          TextButton(
            key: const ValueKey('invite_switch_btn'),
            onPressed: _busy ? null : _switchStep,
            child: Text(switch (_step) {
              _Step.email => l10n.signUpUseInvite,
              _Step.mailCode => l10n.signUpBack,
              _Step.invite => l10n.signUpUseEmail,
            }),
          ),
          if (_step == _Step.email) ...[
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
      keyboardType: switch (_step) {
        _Step.email => TextInputType.emailAddress,
        _Step.mailCode => TextInputType.number,
        _Step.invite => TextInputType.text,
      },
      textCapitalization: _step == _Step.invite
          ? TextCapitalization.characters
          : TextCapitalization.none,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _submit(),
      decoration: InputDecoration(
        labelText: switch (_step) {
          _Step.email => l10n.signUpEmail,
          _Step.mailCode => l10n.signUpCode,
          _Step.invite => l10n.inviteLabel,
        },
        border: const OutlineInputBorder(),
        errorMaxLines: 3,
        errorText: _error,
      ),
    );
  }
}
