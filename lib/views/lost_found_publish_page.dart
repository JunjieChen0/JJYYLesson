import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/lost_found_item.dart';
import '../services/njust_ehall_service.dart';
import '../utils/open_external_link.dart';
import '../widgets/school_site_widgets.dart';
import '../widgets/student_affairs_widgets.dart';

/// Writes a lost & found post. Pops with true once the school has it.
class LostFoundPublishPage extends StatefulWidget {
  const LostFoundPublishPage({
    super.key,
    required this.ehall,
    required this.postType,
    required this.categories,
  });

  final NjustEhallService ehall;
  final LostFoundPostType postType;
  final List<LostFoundCategory> categories;

  @override
  State<LostFoundPublishPage> createState() => _LostFoundPublishPageState();
}

class _LostFoundPublishPageState extends State<LostFoundPublishPage> {
  static const _titleLength = 60;
  static const _descriptionLength = 1000;
  static const _placeLength = 200;
  static const _nameLength = 30;
  static const _contactLength = 100;
  static const _otherCategory = 'WP_QT';

  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _place = TextEditingController(text: appL10n.lostFoundPlaceDefault);
  final _name = TextEditingController();
  final _contact = TextEditingController();
  final _cardName = TextEditingController();
  final _cardNumber = TextEditingController();

  late LostFoundPostType _postType = widget.postType;
  late final _categories = [
    for (final category in widget.categories)
      if (category.id != 'all') category,
  ];
  late String _categoryId = _categories.any((c) => c.id == _otherCategory)
      ? _otherCategory
      : _categories.first.id;
  String _contactType = LostFoundDraft.contactTypes.first;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fillName());
  }

  @override
  void dispose() {
    for (final field in [
      _title,
      _description,
      _place,
      _name,
      _contact,
      _cardName,
      _cardNumber,
    ]) {
      field.dispose();
    }
    super.dispose();
  }

  /// Only a convenience: without an answer the user writes the name.
  Future<void> _fillName() async {
    if (!mounted) return;
    final loginVm = AppScope.of(context).loginViewModel;
    try {
      final name = await loginVm.runWithAutoRelogin(
        widget.ehall.preparePublishing,
      );
      if (mounted && _name.text.isEmpty) _name.text = name;
    } catch (_) {
      // Sending asks again, and shows what is wrong.
    }
  }

  LostFoundDraft get _draft => LostFoundDraft(
    postType: _postType,
    title: _title.text.trim(),
    categoryId: _categoryId,
    description: _description.text.trim(),
    contactName: _name.text.trim(),
    contactType: _contactType,
    contact: _contact.text.trim(),
    place: _place.text.trim(),
    cardName: _cardName.text.trim(),
    cardNumber: _cardNumber.text.trim(),
  );

  /// Keeps a quick second tap from asking again.
  bool _asking = false;

  Future<void> _send() async {
    if (_asking || _sending || !_form.currentState!.validate()) return;
    final l10n = context.l10n;
    final loginVm = AppScope.of(context).loginViewModel;
    final draft = _draft;
    _asking = true;
    final isConfirmed = await confirmLostFound(
      context,
      title: l10n.lostFoundPublishConfirm,
      body: l10n.lostFoundPublishConfirmBody(draft.title, draft.contact),
      action: l10n.lostFoundPublish,
    );
    _asking = false;
    if (!isConfirmed || !mounted) return;
    setState(() => _sending = true);
    var isSent = false;
    try {
      // Signs in again if needed, so that the post itself goes out only once.
      await loginVm.runWithAutoRelogin(widget.ehall.preparePublishing);
      isSent = true;
      final isAccepted = await widget.ehall.publish(draft);
      if (!mounted) return;
      showXgMessage(context, switch (isAccepted) {
        true => l10n.lostFoundPublished,
        false => l10n.lostFoundPublishFailed,
        null => l10n.lostFoundPublishUnclear,
      });
      if (isAccepted ?? false) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      showXgMessage(
        context,
        isSent ? l10n.lostFoundPublishUnclear : describeSiteError(context, e),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isFound = _postType == LostFoundPostType.found;
    return PopScope(
      // Leaving now would hide whether it was posted.
      canPop: !_sending,
      child: XgScaffold(
        title: l10n.lostFoundPublishTitle,
        actions: [
          IconButton(
            tooltip: l10n.lostFound3,
            icon: const Icon(Icons.open_in_new_rounded),
            onPressed: () =>
                openExternalLink(context, NjustEhallService.swzlWebPortalUri),
          ),
        ],
        bottomBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton(
              key: const ValueKey('lost_found_send'),
              onPressed: _sending ? null : _send,
              child: _sending
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.lostFoundPublish),
            ),
          ),
        ),
        body: Form(
          key: _form,
          // All fields stay built, or those scrolled away are not checked.
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: XgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  SegmentedButton<LostFoundPostType>(
                    segments: [
                      for (final type in LostFoundPostType.values)
                        ButtonSegment(value: type, label: Text(type.label)),
                    ],
                    selected: {_postType},
                    onSelectionChanged: (value) =>
                        setState(() => _postType = value.single),
                  ),
                  _field(
                    'title',
                    _title,
                    l10n.lostFoundFieldTitle,
                    _titleLength,
                  ),
                  _choice(
                    label: l10n.lostFoundFieldType,
                    value: _categoryId,
                    options: {for (final c in _categories) c.id: c.name},
                    onChanged: (id) => setState(() => _categoryId = id),
                  ),
                  if (LostFoundDraft.isCard(_categoryId)) ...[
                    _field(
                      'card_name',
                      _cardName,
                      l10n.lostFoundFieldCardName,
                      _nameLength,
                      isRequired: false,
                    ),
                    _field(
                      'card_number',
                      _cardNumber,
                      l10n.lostFoundFieldCardNumber,
                      _nameLength,
                      isRequired: false,
                    ),
                  ],
                  _field(
                    'description',
                    _description,
                    l10n.lostFoundFieldDescription,
                    _descriptionLength,
                    isRequired: isFound,
                    lines: 4,
                  ),
                  if (isFound)
                    _field(
                      'place',
                      _place,
                      l10n.lostFoundFieldPlace,
                      _placeLength,
                    ),
                  _field('name', _name, l10n.lostFoundFieldName, _nameLength),
                  _choice(
                    label: l10n.lostFoundFieldContactType,
                    value: _contactType,
                    options: {
                      for (final type in LostFoundDraft.contactTypes)
                        type: LostFoundItem.contactTypeLabelForCode(type),
                    },
                    onChanged: (type) => setState(() => _contactType = type),
                  ),
                  _field(
                    'contact',
                    _contact,
                    l10n.lostFoundFieldContact,
                    _contactLength,
                  ),
                  Text(
                    l10n.lostFoundPublishHint,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    String key,
    TextEditingController controller,
    String label,
    int maxLength, {
    bool isRequired = true,
    int lines = 1,
  }) => TextFormField(
    key: ValueKey('lost_found_field_$key'),
    controller: controller,
    maxLength: maxLength,
    minLines: lines,
    maxLines: lines == 1 ? 1 : null,
    decoration: InputDecoration(
      labelText: label,
      counterText: '',
      border: const OutlineInputBorder(),
    ),
    validator: (value) => isRequired && (value ?? '').trim().isEmpty
        ? context.l10n.lostFoundRequired
        : null,
  );

  Widget _choice({
    required String label,
    required String value,
    required Map<String, String> options,
    required ValueChanged<String> onChanged,
  }) => DropdownButtonFormField<String>(
    isExpanded: true,
    initialValue: value,
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    ),
    items: [
      for (final MapEntry(:key, :value) in options.entries)
        DropdownMenuItem(value: key, child: Text(value)),
    ],
    onChanged: (value) => value == null ? null : onChanged(value),
  );
}

Future<bool> confirmLostFound(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            key: const ValueKey('lost_found_confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;
