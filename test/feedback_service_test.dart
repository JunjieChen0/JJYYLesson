import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:njust_schedule/services/feedback_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('FeedbackService', () {
    test('submits WxPusher Markdown payload and enforces 30s cooldown', () async {
      var now = DateTime.utc(2026, 12, 2, 3, 0, 0);
      Map<String, dynamic>? capturedBody;

      final client = MockClient((req) async {
        expect(req.url, FeedbackService.wxPusherSendUri);
        expect(req.method, 'POST');
        capturedBody =
            jsonDecode(utf8.decode(req.bodyBytes)) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({'code': 1000, 'msg': '处理成功', 'success': true}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = FeedbackService(
        client: client,
        appToken: 'AT_MOCK_TOKEN',
        uid: 'UID_MOCK_USER',
        nowProvider: () => now,
      );
      addTearDown(service.dispose);

      expect(service.isConfigured, isTrue);

      final first = await service.submit(
        category: FeedbackCategory.schedule,
        content: '周二上午实验课小节时间不对，希望支持 2-3 节。',
        contact: 'QQ 123456',
        appVersion: 'v1.3.6+10136',
        platformLabel: 'android',
        semesterHint: '2026-2027-1 · 13个时段',
      );
      expect(first.success, isTrue);
      expect(capturedBody?['appToken'], 'AT_MOCK_TOKEN');
      expect(capturedBody?['uids'], ['UID_MOCK_USER']);
      expect(capturedBody?['contentType'], 3);
      expect(capturedBody?['verifyPayType'], 0);
      expect(capturedBody?['summary'], startsWith('JJYY课表 · 课表解析：'));
      final md = capturedBody?['content'] as String;
      expect(md, contains('课表解析'));
      expect(md, contains('v1.3.6+10136'));
      expect(md, contains('android'));
      expect(md, contains('2026-2027-1 · 13个时段'));
      expect(md, contains('QQ 123456'));
      expect(md, contains('11:00 (UTC+8)'));

      // Immediate second submission hits 30s cooldown.
      final second = await service.submit(
        category: FeedbackCategory.bug,
        content: '再测试提交一次看看冷却限制是否生效',
        appVersion: 'v1.3.6+10136',
        platformLabel: 'android',
      );
      expect(second.success, isFalse);
      expect(second.cooldownSeconds, 30);

      // Advance 31 seconds -> allowed again.
      now = now.add(const Duration(seconds: 31));
      final third = await service.submit(
        category: FeedbackCategory.feature,
        content: '希望能增加桌面小组件显示今日课程',
        appVersion: 'v1.3.6+10136',
        platformLabel: 'android',
      );
      expect(third.success, isTrue);
    });

    test('validates length, missing config, HTTP errors, and API error codes', () async {
      var called = false;
      var statusCode = 500;
      var bodyJson = <String, dynamic>{'code': 1001, 'msg': 'invalid uid', 'success': false};

      final client = MockClient((_) async {
        called = true;
        return http.Response(jsonEncode(bodyJson), statusCode);
      });

      final unconfigured = FeedbackService(
        client: client,
        appToken: '',
        uid: '',
      );
      expect(unconfigured.isConfigured, isFalse);

      final tooShort = await unconfigured.submit(
        category: FeedbackCategory.other,
        content: '你好呀',
        appVersion: 'v1.3.6',
        platformLabel: 'android',
      );
      expect(tooShort.success, isFalse);
      expect(tooShort.message, contains('至少输入 4 个字'));
      expect(called, isFalse);

      final missingCfg = await unconfigured.submit(
        category: FeedbackCategory.other,
        content: '超过四个字的内容测试',
        appVersion: 'v1.3.6',
        platformLabel: 'android',
      );
      expect(missingCfg.success, isFalse);
      expect(missingCfg.message, contains('未配置推送通道'));
      expect(called, isFalse);

      final configured = FeedbackService(
        client: client,
        appToken: 'AT_MOCK',
        uid: 'UID_MOCK',
      );
      addTearDown(configured.dispose);

      final httpFail = await configured.submit(
        category: FeedbackCategory.bug,
        content: '服务器 500 错误测试内容',
        appVersion: 'v1.3.6',
        platformLabel: 'android',
      );
      expect(httpFail.success, isFalse);
      expect(httpFail.message, contains('HTTP 500'));

      statusCode = 200;
      final apiFail = await configured.submit(
        category: FeedbackCategory.bug,
        content: 'WxPusher 返回非 1000 错误码测试',
        appVersion: 'v1.3.6',
        platformLabel: 'android',
      );
      expect(apiFail.success, isFalse);
      expect(apiFail.message, contains('invalid uid'));
    });

    test('formatPlainText creates structured clipboard fallback text', () {
      final service = FeedbackService(appToken: '', uid: '');
      final text = service.formatPlainText(
        FeedbackSubmission(
          category: FeedbackCategory.feature,
          content: '希望支持深色模式自动切换',
          contact: 'test@example.com',
          appVersion: 'v1.3.6+10136',
          platformLabel: 'android',
          semesterHint: '2026-2027-1',
          submittedAt: DateTime.utc(2026, 12, 2, 2, 0),
        ),
      );
      expect(text, contains('【JJYY课表 意见反馈 - 功能建议】'));
      expect(text, contains('希望支持深色模式自动切换'));
      expect(text, contains('test@example.com'));
      expect(text, contains('v1.3.6+10136'));
    });
  });
}
