import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/schedule_time_format.dart';

enum FeedbackCategory {
  bug('Bug 反馈'),
  schedule('课表解析'),
  feature('功能建议'),
  other('其他');

  const FeedbackCategory(this.label);

  final String label;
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

/// Sends anonymous user feedback directly to the maintainer via WxPusher.
class FeedbackService {
  FeedbackService({
    http.Client? client,
    String? appToken,
    String? uid,
    Duration cooldown = const Duration(seconds: 30),
    DateTime Function()? nowProvider,
  })  : _client = client ?? http.Client(),
        _appToken = appToken ?? defaultAppToken,
        _uid = uid ?? defaultUid,
        _cooldown = cooldown,
        _nowProvider = nowProvider ?? DateTime.now;

  static const String defaultAppToken =
      String.fromEnvironment('WXPUSHER_APP_TOKEN');
  static const String defaultUid = String.fromEnvironment('WXPUSHER_UID');

  static final Uri wxPusherSendUri =
      Uri.parse('https://wxpusher.zjiecode.com/api/send/message');
  static const String _keyLastSentMs = 'last_feedback_sent_ms_v1';
  static const int minContentLength = 4;
  static const int maxContentLength = 1000;

  final http.Client _client;
  final String _appToken;
  final String _uid;
  final Duration _cooldown;
  final DateTime Function() _nowProvider;

  bool get isConfigured =>
      _appToken.trim().isNotEmpty && _uid.trim().isNotEmpty;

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
      return const FeedbackResult(
        success: false,
        message: '请至少输入 $minContentLength 个字的反馈内容',
      );
    }
    if (cleanContent.length > maxContentLength) {
      return const FeedbackResult(
        success: false,
        message: '反馈内容请控制在 $maxContentLength 字以内',
      );
    }
    if (!isConfigured) {
      return const FeedbackResult(
        success: false,
        message: '当前构建未配置推送通道，可点击「复制内容」保存反馈',
      );
    }

    final remaining = await remainingCooldownSeconds();
    if (remaining > 0) {
      return FeedbackResult(
        success: false,
        message: '提交太频繁，请 $remaining 秒后再试',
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
      'appToken': _appToken.trim(),
      'content': buildMarkdown(submission),
      'summary': buildSummary(submission),
      'contentType': 3,
      'uids': [_uid.trim()],
      'verifyPayType': 0,
    });

    try {
      final resp = await _client
          .post(
            wxPusherSendUri,
            headers: const {'Content-Type': 'application/json; charset=utf-8'},
            body: body,
          )
          .timeout(const Duration(seconds: 15));

      if (resp.statusCode != 200) {
        return FeedbackResult(
          success: false,
          message: '反馈发送失败（HTTP ${resp.statusCode}），请稍后重试',
        );
      }

      final decoded = jsonDecode(utf8.decode(resp.bodyBytes));
      if (decoded is! Map<String, dynamic> ||
          decoded['code'] != 1000 ||
          decoded['success'] != true) {
        final msg = (decoded is Map ? decoded['msg']?.toString() : null) ?? '';
        return FeedbackResult(
          success: false,
          message: msg.isNotEmpty ? '发送失败：$msg' : '推送服务返回异常，请稍后重试',
        );
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_keyLastSentMs, _nowProvider().millisecondsSinceEpoch);

      return const FeedbackResult(
        success: true,
        message: '反馈已发送，感谢你的建议！',
      );
    } on TimeoutException {
      return const FeedbackResult(
        success: false,
        message: '网络请求超时，请检查网络连接后重试',
      );
    } catch (_) {
      return const FeedbackResult(
        success: false,
        message: '网络异常无法发送，可先点击「复制内容」保留反馈',
      );
    }
  }
}
