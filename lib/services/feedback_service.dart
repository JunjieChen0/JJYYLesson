import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/schedule_time_format.dart';
import '../l10n/l10n.dart';
import 'relay_client.dart';

enum FeedbackCategory {
  bug('Bug 反馈'),
  schedule('课表解析'),
  feature('功能建议'),
  other('其他');

  const FeedbackCategory(this.label);

  final String label;

  String localizedLabel(AppLocalizations l10n) => switch (this) {
        FeedbackCategory.bug => l10n.feedbackCatBug,
        FeedbackCategory.schedule => l10n.feedbackCatSchedule,
        FeedbackCategory.feature => l10n.feedbackCatFeature,
        FeedbackCategory.other => l10n.feedbackCatOther,
      };
}

class FeedbackSubmission {
  const FeedbackSubmission({
    required this.category,
    required this.content,
    required this.contact,
    required this.appVersion,
    required this.platformLabel,
    required this.semesterHint,
    required this.submittedAt,
  });

  final FeedbackCategory category;
  final String content;
  final String contact;
  final String appVersion;
  final String platformLabel;
  final String semesterHint;
  final DateTime submittedAt;
}

class FeedbackResult {
  const FeedbackResult({
    required this.success,
    required this.message,
    this.cooldownSeconds = 0,
  });

  final bool success;
  final String message;
  final int cooldownSeconds;
}

/// Sends anonymous user feedback to the maintainer through `server/relay`,
/// which keeps the push credentials out of the app.
class FeedbackService {
  FeedbackService({
    http.Client? client,
    Uri? endpoint,
    this._cooldown = const Duration(seconds: 30),
    DateTime Function()? nowProvider,
  })  : _client = client ?? http.Client(),
        _endpoint = endpoint ?? _defaultEndpoint,
        _nowProvider = nowProvider ?? DateTime.now;

  static final Uri serverEndpoint =
      Uri.parse('https://115.29.229.178:5100/feedback');

  /// The browser only lets the page call the server that served it, so the
  /// import-only web build cannot send feedback.
  static Uri? get _defaultEndpoint => isImportOnlyWeb
      ? null
      : isWebRelay
          ? Uri.base.resolve('feedback')
          : serverEndpoint;

  static const String _keyLastSentMs = 'last_feedback_sent_ms_v1';
  static const int minContentLength = 4;
  static const int maxContentLength = 1000;

  final http.Client _client;
  final Uri? _endpoint;
  final Duration _cooldown;
  final DateTime Function() _nowProvider;

  void dispose() => _client.close();

  String buildSummary(FeedbackSubmission submission) {
    final singleLine = submission.content.replaceAll(RegExp(r'\s+'), ' ').trim();
    final raw = 'JJYY课表 · ${submission.category.label}：$singleLine';
    final runes = raw.runes.toList();
    if (runes.length <= 48) return raw;
    return '${String.fromCharCodes(runes.take(45))}...';
  }

  String buildMarkdown(FeedbackSubmission submission) {
    final beijing = ScheduleTimeFormat.nowBeijing(submission.submittedAt);
    final formattedTime = DateFormat('yyyy-MM-dd HH:mm').format(beijing);
    final buf = StringBuffer()
      ..writeln('### JJYY课表 收到新${submission.category.label}')
      ..writeln()
      ..writeln(submission.content)
      ..writeln()
      ..writeln('---')
      ..writeln('- **反馈类型**：${submission.category.label}')
      ..writeln('- **应用版本**：${submission.appVersion}')
      ..writeln('- **运行平台**：${submission.platformLabel}');
    if (submission.semesterHint.trim().isNotEmpty) {
      buf.writeln('- **当前学期**：${submission.semesterHint.trim()}');
    }
    if (submission.contact.trim().isNotEmpty) {
      buf.writeln('- **联系方式**：${submission.contact.trim()}');
    }
    buf.writeln('- **提交时间**：$formattedTime (UTC+8)');
    return buf.toString();
  }

  String formatPlainText(FeedbackSubmission submission) {
    final beijing = ScheduleTimeFormat.nowBeijing(submission.submittedAt);
    final formattedTime = DateFormat('yyyy-MM-dd HH:mm').format(beijing);
    final lines = <String>[
      '【JJYY课表 意见反馈 - ${submission.category.label}】',
      submission.content.trim(),
      '版本: ${submission.appVersion} | 平台: ${submission.platformLabel}',
      if (submission.semesterHint.trim().isNotEmpty)
        '学期: ${submission.semesterHint.trim()}',
      if (submission.contact.trim().isNotEmpty)
        '联系方式: ${submission.contact.trim()}',
      '时间: $formattedTime (UTC+8)',
    ];
    return lines.join('\n');
  }

  Future<int> remainingCooldownSeconds() async {
    if (_cooldown <= Duration.zero) return 0;
    final prefs = await SharedPreferences.getInstance();
    final lastMs = prefs.getInt(_keyLastSentMs);
    if (lastMs == null) return 0;
    final elapsedMs = _nowProvider().millisecondsSinceEpoch - lastMs;
    final remainingMs = _cooldown.inMilliseconds - elapsedMs;
    if (remainingMs <= 0) return 0;
    return (remainingMs / 1000).ceil();
  }

  Future<FeedbackResult> submit({
    required FeedbackCategory category,
    required String content,
    String contact = '',
    required String appVersion,
    required String platformLabel,
    String semesterHint = '',
  }) async {
    final cleanContent = content.trim();
    final cleanContact = contact.trim();

    if (cleanContent.length < minContentLength) {
      return FeedbackResult(
        success: false,
        message: appL10n.feedbackErrTooShort(minContentLength),
      );
    }
    if (cleanContent.length > maxContentLength) {
      return FeedbackResult(
        success: false,
        message: appL10n.feedbackErrTooLong(maxContentLength),
      );
    }
    final endpoint = _endpoint;
    if (endpoint == null) {
      return FeedbackResult(
        success: false,
        message: appL10n.feedbackErrNotConfigured,
      );
    }

    final remaining = await remainingCooldownSeconds();
    if (remaining > 0) {
      return FeedbackResult(
        success: false,
        message: appL10n.feedbackErrCooldown(remaining),
        cooldownSeconds: remaining,
      );
    }

    final submission = FeedbackSubmission(
      category: category,
      content: cleanContent,
      contact: cleanContact,
      appVersion: appVersion,
      platformLabel: platformLabel,
      semesterHint: semesterHint.trim(),
      submittedAt: _nowProvider(),
    );

    final body = jsonEncode({
      'content': buildMarkdown(submission),
      'summary': buildSummary(submission),
    });

    try {
      final resp = await _client
          .post(
            endpoint,
            headers: const {'Content-Type': 'application/json; charset=utf-8'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      if (resp.statusCode != 200) {
        return FeedbackResult(
          success: false,
          message: appL10n.feedbackErrHttp(resp.statusCode),
        );
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_keyLastSentMs, _nowProvider().millisecondsSinceEpoch);

      return FeedbackResult(
        success: true,
        message: appL10n.feedbackSentSuccess,
      );
    } on TimeoutException {
      return FeedbackResult(
        success: false,
        message: appL10n.feedbackErrTimeout,
      );
    } catch (_) {
      return FeedbackResult(
        success: false,
        message: appL10n.feedbackErrNetwork,
      );
    }
  }
}
