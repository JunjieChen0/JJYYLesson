import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/consulting.dart';
import '../models/site_option.dart';
import '../services/consulting_service.dart';
import '../utils/html_blocks.dart';
import '../utils/open_external_link.dart';
import '../widgets/html_blocks_view.dart';
import '../widgets/school_site_widgets.dart';
import '../widgets/student_affairs_widgets.dart';
import 'consulting_page.dart';
import 'lost_found_publish_page.dart';

/// Asks the school something, after its rules were read. Pops with true once
/// the school has the question.
class ConsultingAskPage extends StatefulWidget {
  const ConsultingAskPage({
    super.key,
    required this.service,
    required this.zoneId,
  });

  final ConsultingService service;

  /// Chosen beforehand if it is one of the offices that can be asked.
  final String zoneId;

  @override
  State<ConsultingAskPage> createState() => _ConsultingAskPageState();
}

class _ConsultingAskPageState extends State<ConsultingAskPage> {
  /// Its server has room for a third of its 300 and 4000 bytes in Chinese.
  static const _titleLength = 100;
  static const _textLength = 1200;
  static const _phoneLength = 20;

  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _text = TextEditingController();
  final _wish = TextEditingController();
  final _phone = TextEditingController();

  List<SiteOption> _zones = const [];
  SiteOption? _zone;
  ConsultingType _type = ConsultingType.question;
  bool _wantsNotice = true;
  bool _hasAgreed = false;
  bool _sending = false;

  /// Keeps a quick second tap from asking again.
  bool _confirming = false;

  @override
  void dispose() {
    for (final field in [_title, _text, _wish, _phone]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<ConsultingRules> _prepare() async {
    final rules = await widget.service.prepareAsking(
      AppScope.of(context).loginViewModel.lastStudentId,
    );
    // The user may have signed in with another account on this page.
    final zones = await widget.service.loadZones(renew: true);
    // After a refresh that came too late the form is already in use.
    if (_hasAgreed) return rules;
    _zones = zones;
    _zone = zones.where((zone) => zone.value == widget.zoneId).firstOrNull;
    return rules;
  }

  Future<void> _send() async {
    if (_confirming || _sending || !_form.currentState!.validate()) return;
    final l10n = context.l10n;
    final loginVm = AppScope.of(context).loginViewModel;
    final draft = ConsultingDraft(
      title: _title.text.trim(),
      zone: _zone!,
      type: _type,
      text: _text.text.trim(),
      wish: _wish.text.trim(),
      phone: _phone.text.trim(),
      wantsNotice: _wantsNotice,
    );
    _confirming = true;
    final isConfirmed = await confirmLostFound(
      context,
      title: l10n.consultingConfirm(draft.zone.label),
      body: l10n.consultingPublicHint,
      action: l10n.consultingSend,
    );
    _confirming = false;
    if (!isConfirmed || !mounted) return;
    setState(() => _sending = true);
    var isSent = false;
    try {
      // Signs in again if needed, so that the question goes out only once.
      final name =
          await loginVm.runWithAutoRelogin(widget.service.prepareSending);
      isSent = true;
      final answer = await widget.service.ask(draft, userName: name);
      if (!mounted) return;
      showXgMessage(context, switch (answer) {
        (isAccepted: true, message: _) => l10n.consultingSent,
        (isAccepted: false, message: '') => l10n.consultingRefused,
        (isAccepted: false, :final message) => message,
        null => l10n.consultingUnclear,
      });
      if (answer?.isAccepted ?? false) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      showXgMessage(
        context,
        isSent ? l10n.consultingUnclear : describeSiteError(context, e),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopScope(
      // Leaving now would hide whether it was sent.
      canPop: !_sending,
      child: XgScaffold(
        title: l10n.consultingAsk,
        actions: [
          IconButton(
            tooltip: l10n.schoolSiteOpenSite,
            icon: const Icon(Icons.open_in_new_rounded),
            onPressed: () =>
                openExternalLink(context, ConsultingService.siteUri),
          ),
        ],
        bottomBar: _hasAgreed
            ? SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: FilledButton(
                    key: const ValueKey('consulting_send'),
                    onPressed: _sending ? null : _send,
                    child: _sending
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.consultingSend),
                  ),
                ),
              )
            : null,
        body: _hasAgreed
            ? _buildForm(l10n)
            : XgLoader<ConsultingRules>(
                describeError: describeSiteError,
                loginHint: l10n.consultingNeedsLogin,
                load: _prepare,
                builder: (context, rules) => _RulesView(
                  rules: rules,
                  onAgreed: () => setState(() => _hasAgreed = true),
                ),
              ),
      ),
    );
  }

  Widget _buildForm(AppLocalizations l10n) => Form(
        key: _form,
        // All fields stay built, or those scrolled away are not checked.
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: XgCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                DropdownButtonFormField<SiteOption>(
                  key: const ValueKey('consulting_field_zone'),
                  isExpanded: true,
                  menuMaxHeight: 420,
                  initialValue: _zone,
                  decoration: InputDecoration(
                    labelText: l10n.consultingZone,
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    for (final zone in _zones)
                      DropdownMenuItem(
                        value: zone,
                        child:
                            Text(zone.label, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  validator: (value) =>
                      value == null ? l10n.consultingZoneRequired : null,
                  onChanged: (value) => setState(() => _zone = value),
                ),
                DropdownButtonFormField<ConsultingType>(
                  isExpanded: true,
                  initialValue: _type,
                  decoration: InputDecoration(
                    labelText: l10n.consultingType,
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    for (final type in ConsultingType.values)
                      DropdownMenuItem(
                        value: type,
                        child: Text(consultingTypeLabel(l10n, type)),
                      ),
                  ],
                  onChanged: (value) =>
                      setState(() => _type = value ?? _type),
                ),
                _field('title', _title, l10n.consultingFieldTitle, _titleLength),
                _field(
                  'text',
                  _text,
                  l10n.consultingText,
                  _textLength,
                  lines: 5,
                ),
                if (_type == ConsultingType.complaint)
                  _field(
                    'wish',
                    _wish,
                    l10n.consultingWish,
                    _textLength,
                    lines: 3,
                  ),
                _field(
                  'phone',
                  _phone,
                  l10n.consultingFieldPhone,
                  _phoneLength,
                  keyboard: TextInputType.phone,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.consultingNotice),
                  value: _wantsNotice,
                  onChanged: (value) => setState(() => _wantsNotice = value),
                ),
                Text(
                  l10n.consultingAskHint,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      );

  Widget _field(
    String key,
    TextEditingController controller,
    String label,
    int maxLength, {
    int lines = 1,
    TextInputType? keyboard,
  }) =>
      TextFormField(
        key: ValueKey('consulting_field_$key'),
        controller: controller,
        maxLength: maxLength,
        minLines: lines,
        maxLines: lines == 1 ? 1 : null,
        keyboardType: keyboard,
        decoration: InputDecoration(
          labelText: label,
          alignLabelWithHint: true,
          counterText: lines == 1 ? '' : null,
          border: const OutlineInputBorder(),
        ),
        validator: (value) => (value ?? '').trim().isEmpty
            ? context.l10n.lostFoundRequired
            : null,
      );
}

/// The school's rules, which its own page also shows for some seconds before
/// they can be agreed to.
class _RulesView extends StatefulWidget {
  const _RulesView({required this.rules, required this.onAgreed});

  final ConsultingRules rules;
  final VoidCallback onAgreed;

  @override
  State<_RulesView> createState() => _RulesViewState();
}

class _RulesViewState extends State<_RulesView> {
  static const _longestWait = 60;

  late final _blocks = parseHtmlBlocks(widget.rules.html);
  late int _seconds = math.min(widget.rules.seconds, _longestWait);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (_seconds <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _seconds--);
      if (_seconds <= 0) timer.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        XgCard(
          title: l10n.consultingPublicTitle,
          child: Text(l10n.consultingPublicHint),
        ),
        if (_blocks.isNotEmpty)
          XgCard(
            title: l10n.consultingRules,
            child: HtmlBlocksView(_blocks),
          ),
        FilledButton(
          key: const ValueKey('consulting_agree'),
          onPressed: _seconds > 0 ? null : widget.onAgreed,
          child: Text(
            _seconds > 0
                ? l10n.consultingAgreeIn(_seconds)
                : l10n.consultingAgree,
          ),
        ),
      ],
    );
  }
}
