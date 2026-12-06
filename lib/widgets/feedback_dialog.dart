import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/app_update_service.dart';
import '../services/feedback_service.dart';
import '../l10n/l10n.dart';

class FeedbackDialog extends StatefulWidget {
  const FeedbackDialog({
    super.key,
    required this.service,
    required this.appVersion,
    this.semesterHint = '',
  });

  final FeedbackService service;
  final String appVersion;
  final String semesterHint;

  static Future<bool?> show(
    BuildContext context, {
    required FeedbackService service,
    required String appVersion,
    String semesterHint = '',
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => FeedbackDialog(
        service: service,
        appVersion: appVersion,
        semesterHint: semesterHint,
      ),
    );
  }

  @override
  State<FeedbackDialog> createState() => _FeedbackDialogState();
}

class _FeedbackDialogState extends State<FeedbackDialog> {
  final _contentCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();

  FeedbackCategory _category = FeedbackCategory.bug;
  bool _submitting = false;
  String? _errorMessage;
  bool _copiedNotice = false;
  bool _copiedRepoNotice = false;

  String get _platformLabel =>
      kIsWeb ? 'Web' : defaultTargetPlatform.name;

  @override
  void dispose() {
    _contentCtrl.dispose();
    _contactCtrl.dispose();
    super.dispose();
  }

  FeedbackSubmission _buildDraft() => FeedbackSubmission(
        category: _category,
        content: _contentCtrl.text.trim(),
        contact: _contactCtrl.text.trim(),
        appVersion: widget.appVersion,
        platformLabel: _platformLabel,
        semesterHint: widget.semesterHint,
        submittedAt: DateTime.now(),
      );

  Future<void> _copyDraft() async {
    final text = widget.service.formatPlainText(_buildDraft());
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    setState(() {
      _copiedNotice = true;
      _copiedRepoNotice = false;
    });
  }

  Future<void> _copyRepoUrl() async {
    await Clipboard.setData(
      const ClipboardData(text: AppUpdateService.cnbRepoUrl),
    );
    if (!mounted) return;
    setState(() {
      _copiedRepoNotice = true;
      _copiedNotice = false;
    });
  }

  Future<void> _openRepoUrl() async {
    final uri = Uri.parse(AppUpdateService.cnbRepoUrl);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _errorMessage = null;
      _copiedNotice = false;
      _copiedRepoNotice = false;
    });

    final result = await widget.service.submit(
      category: _category,
      content: _contentCtrl.text,
      contact: _contactCtrl.text,
      appVersion: widget.appVersion,
      platformLabel: _platformLabel,
      semesterHint: widget.semesterHint,
    );

    if (!mounted) return;
    if (result.success) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _submitting = false;
      _errorMessage = result.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final canSubmit = !_submitting &&
        _contentCtrl.text.trim().length >= FeedbackService.minContentLength;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.feedback_outlined, color: scheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      context.l10n.feedback0,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                context.l10n.feedback1,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final cat in FeedbackCategory.values)
                    ChoiceChip(
                      label: Text(cat.localizedLabel(context.l10n)),
                      selected: _category == cat,
                      onSelected: _submitting
                          ? null
                          : (_) => setState(() => _category = cat),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _contentCtrl,
                enabled: !_submitting,
                minLines: 4,
                maxLines: 6,
                maxLength: FeedbackService.maxContentLength,
                onChanged: (_) => setState(() {
                  _errorMessage = null;
                  _copiedNotice = false;
                  _copiedRepoNotice = false;
                }),
                decoration: InputDecoration(
                  hintText: context.l10n.feedback2,
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _contactCtrl,
                enabled: !_submitting,
                maxLength: 80,
                decoration: InputDecoration(
                  labelText: context.l10n.feedback3,
                  hintText: context.l10n.feedback4,
                  counterText: '',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n.feedback5(widget.appVersion),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 11.5,
                      color: scheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.code_rounded,
                      size: 18,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: _openRepoUrl,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              context.l10n.feedback6,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            Text(
                              AppUpdateService.cnbRepoUrl,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.primary,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: context.l10n.feedback7,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.copy_rounded, size: 17),
                      onPressed: _copyRepoUrl,
                    ),
                  ],
                ),
              ),
              if (_copiedRepoNotice) ...[
                const SizedBox(height: 6),
                Text(
                  context.l10n.feedback8,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              if (_errorMessage != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.errorContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 18,
                        color: scheme.onErrorContainer,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: scheme.onErrorContainer,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _copyDraft,
                        child: Text(
                          context.l10n.feedback9,
                          style: TextStyle(color: scheme.onErrorContainer),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_copiedNotice) ...[
                const SizedBox(height: 8),
                Text(
                  context.l10n.feedback10,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: scheme.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _submitting || _contentCtrl.text.trim().isEmpty
                        ? null
                        : _copyDraft,
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: Text(context.l10n.feedback11),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: canSubmit ? _submit : null,
                      icon: _submitting
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: scheme.onPrimary,
                              ),
                            )
                          : const Icon(Icons.send_rounded, size: 18),
                      label: Text(_submitting ? context.l10n.feedback12 : context.l10n.feedback13),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
