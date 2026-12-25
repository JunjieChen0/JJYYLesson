import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../l10n/l10n.dart';
import '../models/student_leave_models.dart';
import '../services/student_leave_service.dart';
import '../utils/html_text.dart';
import '../widgets/signature_pad.dart';
import '../widgets/student_affairs_widgets.dart';

enum LeaveFormResult { submitted, unknown }

/// Asks for leave with the same questions and rules as the school's form.
class StudentLeaveFormPage extends StatefulWidget {
  const StudentLeaveFormPage({
    super.key,
    required this.service,
    required this.form,
  });

  final StudentLeaveService service;
  final LeaveFormData form;

  @override
  State<StudentLeaveFormPage> createState() => _StudentLeaveFormPageState();
}

class _StudentLeaveFormPageState extends State<StudentLeaveFormPage> {
  static final _phonePattern = RegExp(r'^(1\d{10}|\d{3,4}-\d{7,8})$');

  final _formKey = GlobalKey<FormState>();
  late final _phone = TextEditingController(text: widget.form.student.phone);
  late final _guardian =
      TextEditingController(text: widget.form.student.guardianName);
  late final _guardianPhone =
      TextEditingController(text: widget.form.student.guardianPhone);
  final _reason = TextEditingController();
  final _address = TextEditingController();
  final _trip = TextEditingController();
  final _contact = TextEditingController();
  final _relation = TextEditingController();
  final _contactPhone = TextEditingController();

  String? _type;
  bool? _toldGuardian;
  DateTime? _begin;
  DateTime? _end;
  DateTime? _outBegin;
  DateTime? _outEnd;
  List<LeaveArea> _destination = const [];
  List<LeaveMaterial> _materials = const [];
  bool _dirty = false;
  bool _checked = false;
  bool _busy = false;

  @override
  void dispose() {
    for (final controller in [
      _phone, _guardian, _guardianPhone, _reason, _address, //
      _trip, _contact, _relation, _contactPhone,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _change(VoidCallback update) => setState(() {
        update();
        _dirty = true;
      });

  Future<void> _pickTime(
    DateTime? current,
    DateTime? fallback,
    void Function(DateTime time) onPicked,
  ) async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final initial = current ?? fallback ?? now;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2, 12, 31),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    _change(
      () => onPicked(
        DateTime(date.year, date.month, date.day, time.hour, time.minute),
      ),
    );
  }

  Future<void> _pickArea() async {
    FocusScope.of(context).unfocus();
    final path = await showModalBottomSheet<List<LeaveArea>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _AreaSheet(areas: widget.form.areas),
    );
    if (path != null && mounted) _change(() => _destination = path);
  }

  Future<void> _addPictures() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    final added = <LeaveMaterial>[];
    var refused = false;
    for (final file in files) {
      final type = file.name.split('.').last.toLowerCase();
      if (!StudentLeaveService.materialTypes.contains(type) ||
          (await file.length() ?? 0) > StudentLeaveService.maxMaterialBytes) {
        refused = true;
        continue;
      }
      added.add(LeaveMaterial(name: file.name, bytes: await file.readAsBytes()));
    }
    if (!mounted) return;
    if (added.isNotEmpty) {
      _change(() => _materials = [..._materials, ...added]);
    }
    if (refused) showXgMessage(context, context.l10n.leavePictureRefused);
  }

  LeaveRequest? _collect() {
    final valid = _formKey.currentState!.validate();
    setState(() => _checked = true);
    if (!valid ||
        _type == null ||
        _toldGuardian == null ||
        _begin == null ||
        _end == null ||
        _outBegin == null ||
        _outEnd == null ||
        _destination.isEmpty) {
      showXgMessage(context, context.l10n.leaveIncomplete);
      return null;
    }
    final request = LeaveRequest(
      phone: _phone.text.trim(),
      typeCode: _type!,
      beginsAt: _begin!,
      endsAt: _end!,
      reason: _reason.text.trim(),
      guardianName: _guardian.text.trim(),
      guardianPhone: _guardianPhone.text.trim(),
      toldGuardian: _toldGuardian!,
      destination: _destination,
      address: _address.text.trim(),
      outBeginsAt: _outBegin!,
      outEndsAt: _outEnd!,
      trip: _trip.text.trim(),
      contact: _contact.text.trim(),
      contactRelation: _relation.text.trim(),
      contactPhone: _contactPhone.text.trim(),
      materials: _materials,
    );
    final problem = StudentLeaveService.checkTimes(
      request,
      widget.form.config,
      now: DateTime.now(),
    );
    if (problem == null) return request;
    showXgMessage(context, problem);
    return null;
  }

  Future<void> _next() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final request = _collect();
    if (request == null) return;
    final loginVm = AppScope.of(context).loginViewModel;
    setState(() => _busy = true);
    try {
      final problem = await loginVm.runWithAutoRelogin(
        () => widget.service.checkLimit(request, widget.form),
      );
      if (!mounted) return;
      if (problem != null) return showXgMessage(context, problem);
      final consent = await _askConsent();
      if (consent == null || !mounted) return;
      await loginVm.runWithAutoRelogin(
        () => widget.service.submit(
          request,
          widget.form,
          signature: consent.signature,
        ),
      );
      if (mounted) Navigator.pop(context, LeaveFormResult.submitted);
    } on LeaveOutcomeUnknown {
      await _tellUnknown();
    } catch (e) {
      if (mounted) showXgMessage(context, describeXgError(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The last step before sending. Null when the student went back.
  Future<_Consent?> _askConsent() async {
    final config = widget.form.config;
    if (config.needsPromise || config.needsSignature) {
      return Navigator.push(
        context,
        MaterialPageRoute<_Consent>(
          builder: (_) => _PromisePage(
            config: config,
            studentName: widget.form.student.name,
          ),
        ),
      );
    }
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.leaveSubmit),
        content: Text(l10n.leaveSubmitAsk),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.panCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.leaveSubmit),
          ),
        ],
      ),
    );
    return confirmed == true ? const _Consent(null) : null;
  }

  Future<void> _tellUnknown() async {
    if (!mounted) return;
    final l10n = context.l10n;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.leaveUnknownTitle),
        content: Text(l10n.leaveUnknownBody),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.leaveCheckList),
          ),
        ],
      ),
    );
    if (mounted) Navigator.pop(context, LeaveFormResult.unknown);
  }

  Future<void> _confirmDiscard() async {
    if (_busy) return;
    final l10n = context.l10n;
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.leaveDiscardTitle),
        content: Text(l10n.leaveDiscardBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.leaveDiscard),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.leaveKeep),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopScope(
      canPop: !_dirty && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: XgScaffold(
        title: l10n.leaveFormTitle,
        bottomBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton(
              key: const ValueKey('leave_next'),
              onPressed: _busy ? null : _next,
              child: Text(_busy ? l10n.leaveSubmitting : l10n.leaveNext),
            ),
          ),
        ),
        body: Form(
          key: _formKey,
          onChanged: () {
            if (!_dirty) setState(() => _dirty = true);
          },
          // Every field is built at once, so that all of them are checked.
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: AbsorbPointer(
              absorbing: _busy,
              child: Column(
                children: [
                  _buildLeaveSection(),
                  _buildOutSection(),
                  _buildMaterialSection(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLeaveSection() {
    final l10n = context.l10n;
    final begin = _begin;
    final end = _end;
    final length =
        begin != null && end != null && end.isAfter(begin)
            ? end.difference(begin)
            : null;
    return XgCard(
      title: l10n.leaveInfo,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          XgField(l10n.leaveTerm, widget.form.term.name),
          _label(l10n.leaveType, missing: _type == null),
          Wrap(
            spacing: 8,
            children: [
              for (final type in widget.form.types)
                ChoiceChip(
                  label: Text(type.name),
                  selected: _type == type.code,
                  onSelected: (_) => _change(() => _type = type.code),
                ),
            ],
          ),
          _buildTime(
            l10n.leaveBegin,
            const ValueKey('leave_begin'),
            _begin,
            null,
            (time) {
              _begin = time;
              _outBegin ??= time;
            },
          ),
          _buildTime(
            l10n.leaveEnd,
            const ValueKey('leave_end'),
            _end,
            _begin,
            (time) {
              _end = time;
              _outEnd ??= time;
            },
          ),
          if (length != null)
            XgField(
              l10n.leaveLength,
              l10n.leaveDuration(
                length.inDays,
                length.inHours % 24,
                length.inMinutes % 60,
              ),
            ),
          _buildText(l10n.leaveReason, _reason, maxLength: 100, lines: 3),
          _buildText(l10n.leavePhone, _phone, maxLength: 11, isPhone: true),
          _buildText(l10n.leaveGuardian, _guardian, maxLength: 30),
          _buildText(
            l10n.leaveGuardianPhone,
            _guardianPhone,
            maxLength: 13,
            isPhone: true,
          ),
          _label(l10n.leaveToldGuardian, missing: _toldGuardian == null),
          Wrap(
            spacing: 8,
            children: [
              for (final told in [true, false])
                ChoiceChip(
                  key: ValueKey('leave_told_$told'),
                  label: Text(told ? l10n.leaveYes : l10n.leaveNo),
                  selected: _toldGuardian == told,
                  onSelected: (_) => _change(() => _toldGuardian = told),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOutSection() {
    final l10n = context.l10n;
    return XgCard(
      title: l10n.leaveOutInfo,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildChoice(
            l10n.leavePlace,
            const ValueKey('leave_area'),
            _destination.isEmpty ? null : _destination.last.fullName,
            _pickArea,
          ),
          _buildText(l10n.leaveAddress, _address, maxLength: 50),
          _buildTime(
            l10n.leaveOutBegin,
            const ValueKey('leave_out_begin'),
            _outBegin,
            _begin,
            (time) => _outBegin = time,
          ),
          _buildTime(
            l10n.leaveOutEnd,
            const ValueKey('leave_out_end'),
            _outEnd,
            _end,
            (time) => _outEnd = time,
          ),
          _buildText(l10n.leaveTrip, _trip, maxLength: 100, lines: 3),
          _buildText(l10n.leaveContact, _contact, maxLength: 30),
          _buildText(l10n.leaveRelation, _relation, maxLength: 30),
          _buildText(
            l10n.leaveContactPhone,
            _contactPhone,
            maxLength: 13,
            isPhone: true,
          ),
        ],
      ),
    );
  }

  Widget _buildMaterialSection() {
    final l10n = context.l10n;
    final hint = widget.form.config.materialHint;
    return XgCard(
      title: l10n.leaveMaterials,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The school's own hint is sometimes just a placeholder.
          if (hint.isNotEmpty && !RegExp(r'^x+$').hasMatch(hint)) Text(hint),
          Text(
            l10n.leaveMaterialsHint,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          for (final material in _materials)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.image_rounded),
              title: Text(material.name, overflow: TextOverflow.ellipsis),
              trailing: IconButton(
                tooltip: l10n.panClose,
                icon: const Icon(Icons.close_rounded),
                onPressed: () => _change(
                  () => _materials = [
                    for (final other in _materials)
                      if (!identical(other, material)) other,
                  ],
                ),
              ),
            ),
          TextButton.icon(
            onPressed: _addPictures,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: Text(l10n.leaveAddPicture),
          ),
        ],
      ),
    );
  }

  Widget _label(String text, {required bool missing}) {
    final scheme = Theme.of(context).colorScheme;
    final marked = missing && _checked;
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: Text(
        marked ? '$text · ${context.l10n.leaveChoose}' : text,
        style: TextStyle(
          color: marked ? scheme.error : scheme.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _buildTime(
    String label,
    Key key,
    DateTime? value,
    DateTime? fallback,
    void Function(DateTime time) onPicked,
  ) =>
      _buildChoice(
        label,
        key,
        value == null ? null : StudentLeaveService.timeFormat.format(value),
        () => _pickTime(value, fallback, onPicked),
      );

  Widget _buildChoice(
    String label,
    Key key,
    String? value,
    VoidCallback onTap,
  ) =>
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: InkWell(
          key: key,
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: InputDecorator(
            isEmpty: value == null,
            decoration: InputDecoration(
              labelText: label,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              suffixIcon: const Icon(Icons.expand_more_rounded),
              errorText:
                  value == null && _checked ? context.l10n.leaveChoose : null,
            ),
            child: value == null ? null : Text(value),
          ),
        ),
      );

  Widget _buildText(
    String label,
    TextEditingController controller, {
    required int maxLength,
    int lines = 1,
    bool isPhone = false,
  }) =>
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: TextFormField(
          controller: controller,
          maxLength: maxLength,
          minLines: lines,
          maxLines: lines,
          keyboardType: isPhone ? TextInputType.phone : null,
          decoration: InputDecoration(
            labelText: label,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          validator: (value) {
            final text = value?.trim() ?? '';
            if (text.isEmpty) return context.l10n.leaveRequired;
            return isPhone && !_phonePattern.hasMatch(text)
                ? context.l10n.leaveBadPhone
                : null;
          },
        ),
      );
}

/// Walks down from province to county.
class _AreaSheet extends StatefulWidget {
  const _AreaSheet({required this.areas});

  final List<LeaveArea> areas;

  @override
  State<_AreaSheet> createState() => _AreaSheetState();
}

class _AreaSheetState extends State<_AreaSheet> {
  List<LeaveArea> _path = const [];

  void _choose(LeaveArea area) {
    final path = [..._path, area];
    if (area.children.isEmpty) {
      Navigator.pop(context, path);
    } else {
      setState(() => _path = path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final areas = _path.isEmpty ? widget.areas : _path.last.children;
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.6,
        child: Column(
          children: [
            ListTile(
              leading: _path.isEmpty
                  ? null
                  : IconButton(
                      tooltip:
                          MaterialLocalizations.of(context).backButtonTooltip,
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed: () => setState(
                        () => _path = _path.sublist(0, _path.length - 1),
                      ),
                    ),
              title: Text(
                _path.isEmpty
                    ? context.l10n.leavePlace
                    : _path.map((area) => area.name).join(' / '),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                key: ValueKey(_path.length),
                itemCount: areas.length,
                itemBuilder: (_, index) => ListTile(
                  title: Text(areas[index].name),
                  trailing: areas[index].children.isEmpty
                      ? null
                      : const Icon(Icons.chevron_right_rounded),
                  onTap: () => _choose(areas[index]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Consent {
  const _Consent(this.signature);

  final Uint8List? signature;
}

/// The promise the school asks for, with the signature under it.
class _PromisePage extends StatefulWidget {
  const _PromisePage({required this.config, required this.studentName});

  final LeaveConfig config;
  final String studentName;

  @override
  State<_PromisePage> createState() => _PromisePageState();
}

class _PromisePageState extends State<_PromisePage> {
  final _signature = SignatureController();
  bool _closing = false;

  @override
  void dispose() {
    _signature.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_closing) return;
    if (!widget.config.needsSignature) {
      return Navigator.pop(context, const _Consent(null));
    }
    if (_signature.isEmpty) {
      return showXgMessage(context, context.l10n.leaveSignMissing);
    }
    _closing = true;
    final picture = await _signature.toPng();
    if (mounted) Navigator.pop(context, _Consent(picture));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final today = MaterialLocalizations.of(context)
        .formatShortDate(DateTime.now());
    return XgScaffold(
      title: l10n.leavePromiseTitle,
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: XgCard(
                  child: Text(
                    widget.config.needsPromise
                        ? htmlToText(widget.config.promiseHtml)
                        : l10n.leaveSubmitAsk,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(height: 1.6),
                  ),
                ),
              ),
            ),
            Text('${l10n.leaveApplicant(widget.studentName)}  $today'),
            if (widget.config.needsSignature) ...[
              Row(
                children: [
                  Expanded(child: Text(l10n.leaveSignHere)),
                  TextButton(
                    onPressed: _signature.clear,
                    child: Text(l10n.leaveSignAgain),
                  ),
                ],
              ),
              SignaturePad(controller: _signature),
            ],
            const SizedBox(height: 12),
            FilledButton(
              key: const ValueKey('leave_submit'),
              onPressed: _confirm,
              child: Text(l10n.leaveSubmit),
            ),
          ],
        ),
      ),
    );
  }
}
