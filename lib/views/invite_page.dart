import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../services/relay_invite.dart';

/// Asks for the invite code before the web relay can be used.
class InvitePage extends StatefulWidget {
  const InvitePage({super.key, required this.invite});

  final RelayInvite invite;

  @override
  State<InvitePage> createState() => _InvitePageState();
}

class _InvitePageState extends State<InvitePage> {
  final _codeCtrl = TextEditingController();
  bool _busy = false;
  InviteResult? _result;

  @override
  void initState() {
    super.initState();
    // A code can be disabled while another page covers this one.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    });
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _codeCtrl.text.trim().isEmpty) return;
    setState(() {
      _busy = true;
      _result = null;
    });
    final result = await widget.invite.submit(_codeCtrl.text);
    // On success the app replaces this page.
    if (!mounted) return;
    setState(() {
      _busy = false;
      _result = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.inviteTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.inviteBody),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('invite_code_field'),
            controller: _codeCtrl,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: l10n.inviteLabel,
              border: const OutlineInputBorder(),
              errorMaxLines: 3,
              errorText: switch (_result) {
                InviteResult.rejected => l10n.inviteRejected,
                InviteResult.limited => l10n.inviteLimited,
                InviteResult.unreachable => l10n.inviteUnreachable,
                InviteResult.accepted || null => null,
              },
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const ValueKey('invite_submit_btn'),
            onPressed: _busy ? null : _submit,
            child: Text(l10n.inviteSubmit),
          ),
        ],
      ),
    );
  }
}
