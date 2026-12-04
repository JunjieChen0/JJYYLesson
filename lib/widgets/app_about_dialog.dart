import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/app_update_service.dart';

/// Top-right action button opening the unified application & developer dialog.
class AppAboutActionButton extends StatelessWidget {
  const AppAboutActionButton({
    super.key,
    this.compact = false,
  });

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: '关于',
      visualDensity: compact ? VisualDensity.compact : null,
      padding: compact ? const EdgeInsets.symmetric(horizontal: 6) : null,
      constraints: compact
          ? const BoxConstraints(minWidth: 36, minHeight: 36)
          : null,
      icon: const Icon(Icons.info_outline_rounded, size: 21),
      onPressed: () => AppAboutDialog.show(context),
    );
  }
}

/// Unified "About JJYY课表" dialog showing developer metadata and dual repos.
class AppAboutDialog extends StatelessWidget {
  const AppAboutDialog({
    super.key,
    this.messenger,
  });

  static const String developerName = '陈俊杰';
  static const String departmentName = '计算机科学与工程学院';
  static const String universityName = '南京理工大学';
  static const String developerEmail = 'junjie_chen@njust.edu.cn';
  static const String cnbRepoUrl = AppUpdateService.cnbRepoUrl;
  static const String githubRepoUrl = AppUpdateService.githubRepoUrl;

  final ScaffoldMessengerState? messenger;

  static Future<void> show(BuildContext context) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    return showDialog<void>(
      context: context,
      builder: (_) => AppAboutDialog(messenger: messenger),
    );
  }

  Future<void> _copyText(
    BuildContext context, {
    required String value,
    required String label,
  }) async {
    await Clipboard.setData(ClipboardData(text: value));
    final targetMessenger = messenger ?? ScaffoldMessenger.maybeOf(context);
    if (targetMessenger != null) {
      targetMessenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('已复制$label：$value')));
    }
  }

  Future<void> _launchExternal(
    BuildContext context, {
    required String url,
    required String label,
  }) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        await _copyText(context, value: valueForFallback(url), label: label);
      }
    } catch (_) {
      if (context.mounted) {
        await _copyText(context, value: valueForFallback(url), label: label);
      }
    }
  }

  static String valueForFallback(String url) =>
      url.startsWith('mailto:') ? url.substring('mailto:'.length) : url;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 居中的应用标识：大图标 + 名称 + 版本 + 简介。
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [scheme.primaryContainer, scheme.tertiaryContainer],
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Icon(
                    Icons.school_rounded,
                    size: 40,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'JJYY课表',
                textAlign: TextAlign.center,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'v${AppUpdateService.fallbackVersionName}'
                    ' (${AppUpdateService.fallbackVersionCode})',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '南京理工大学课表与校园学业助手',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),

              _SectionLabel(text: '开发者', textTheme: textTheme),
              const SizedBox(height: 6),
              // Developer & affiliation card.
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.45),
                  ),
                ),
                child: Column(
                  children: [
                    _InfoRow(
                      icon: Icons.person_outline_rounded,
                      label: '开发者',
                      value: developerName,
                      scheme: scheme,
                    ),
                    const Divider(height: 16),
                    _InfoRow(
                      icon: Icons.account_balance_outlined,
                      label: '单位',
                      value: departmentName,
                      secondaryHint: universityName,
                      scheme: scheme,
                    ),
                    const Divider(height: 16),
                    _InfoRow(
                      icon: Icons.alternate_email_rounded,
                      label: '邮箱',
                      value: developerEmail,
                      singleLineValue: true,
                      scheme: scheme,
                      trailing: [
                        IconButton(
                          key: const ValueKey('about_copy_email_btn'),
                          tooltip: '复制邮箱',
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 30,
                            minHeight: 30,
                          ),
                          icon: const Icon(Icons.copy_rounded, size: 17),
                          onPressed: () => _copyText(
                            context,
                            value: developerEmail,
                            label: '邮箱',
                          ),
                        ),
                        IconButton(
                          key: const ValueKey('about_mail_email_btn'),
                          tooltip: '发送邮件',
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 30,
                            minHeight: 30,
                          ),
                          icon: Icon(
                            Icons.mail_outline_rounded,
                            size: 18,
                            color: scheme.primary,
                          ),
                          onPressed: () => _launchExternal(
                            context,
                            url: 'mailto:$developerEmail',
                            label: '邮箱',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              _SectionLabel(text: '代码与发布仓库', textTheme: textTheme),
              const SizedBox(height: 6),

              _RepoCard(
                title: 'CNB 国内仓库',
                url: cnbRepoUrl,
                copyButtonKey: const ValueKey('about_copy_cnb_btn'),
                openButtonKey: const ValueKey('about_open_cnb_btn'),
                onCopy: () => _copyText(
                  context,
                  value: cnbRepoUrl,
                  label: 'CNB 仓库地址',
                ),
                onOpen: () => _launchExternal(
                  context,
                  url: cnbRepoUrl,
                  label: 'CNB 仓库地址',
                ),
              ),
              const SizedBox(height: 8),
              _RepoCard(
                title: 'GitHub 开源仓库',
                url: githubRepoUrl,
                copyButtonKey: const ValueKey('about_copy_github_btn'),
                openButtonKey: const ValueKey('about_open_github_btn'),
                onCopy: () => _copyText(
                  context,
                  value: githubRepoUrl,
                  label: 'GitHub 仓库地址',
                ),
                onOpen: () => _launchExternal(
                  context,
                  url: githubRepoUrl,
                  label: 'GitHub 仓库地址',
                ),
              ),

              const SizedBox(height: 20),
              FilledButton.tonal(
                key: const ValueKey('about_close_btn'),
                onPressed: () => Navigator.pop(context),
                child: const Text('关闭'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text, required this.textTheme});

  final String text;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.secondaryHint,
    this.singleLineValue = false,
    required this.scheme,
    this.trailing = const [],
  });

  final IconData icon;
  final String label;
  final String value;
  final String? secondaryHint;
  // 邮箱等不宜断行的值：保持单行，空间不足时整体等比缩小。
  final bool singleLineValue;
  final ColorScheme scheme;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: scheme.primary),
        const SizedBox(width: 8),
        SizedBox(
          width: 44,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (singleLineValue)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    softWrap: false,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              else
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              if (secondaryHint != null)
                Text(
                  secondaryHint!,
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
        ...trailing,
      ],
    );
  }
}

class _RepoCard extends StatelessWidget {
  const _RepoCard({
    required this.title,
    required this.url,
    required this.copyButtonKey,
    required this.openButtonKey,
    required this.onCopy,
    required this.onOpen,
  });

  final String title;
  final String url;
  final Key copyButtonKey;
  final Key openButtonKey;
  final VoidCallback onCopy;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.code_rounded, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                key: copyButtonKey,
                tooltip: '复制地址',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: const Icon(Icons.copy_rounded, size: 17),
                onPressed: onCopy,
              ),
              IconButton(
                key: openButtonKey,
                tooltip: '在浏览器打开',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: Icon(
                  Icons.open_in_new_rounded,
                  size: 18,
                  color: scheme.primary,
                ),
                onPressed: onOpen,
              ),
            ],
          ),
          // 地址独占整行完整显示；仍放不下时在 “/” 处换行，不再省略。
          Padding(
            padding: const EdgeInsets.only(left: 26, right: 6),
            child: Text(
              url,
              style: TextStyle(
                fontSize: 11.5,
                fontFamily: 'monospace',
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
