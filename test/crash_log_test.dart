import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/services/crash_log.dart';
import 'package:njust_schedule/services/diagnostic_log.dart';
import 'package:njust_schedule/views/startup_error_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('a token after its scheme is taken out too', () {
    for (final line in [
      'synjones-auth: bearer eyJhbGci.x',
      'Authorization: Basic eyJhbGci.x',
      '{Authorization: Bearer eyJhbGci.x}',
    ]) {
      expect(DiagnosticLog.sanitize(line), isNot(contains('eyJ')));
    }
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('errors survive a restart without personal data', () async {
    await CrashLog.record(
      StateError('GET https://x/login?xh=924100001234&uuid=abc-123456'),
      StackTrace.fromString('#0 main;jsessionid=SECRET1'),
    );

    final log = DiagnosticLog();
    await CrashLog.restoreInto(log);
    final text = log.exportText();
    expect(text, contains('[CRASH]'));
    expect(text, contains('https://x/login'));
    expect(text, contains('#0 main'));
    for (final secret in ['924100001234', 'abc-123456', 'SECRET1']) {
      expect(text, isNot(contains(secret)));
    }

    await CrashLog.clear();
    final cleared = DiagnosticLog();
    await CrashLog.restoreInto(cleared);
    expect(cleared.entries, isEmpty);
  });

  test('keeps the latest errors and skips repeats', () async {
    final log = DiagnosticLog();
    for (var i = 0; i < CrashLog.maxEntries + 2; i++) {
      await CrashLog.record('error $i ${'x' * 1000}', null, log: log);
      await CrashLog.record('error $i ${'x' * 1000}', null, log: log);
    }
    expect(log.entries, hasLength(CrashLog.maxEntries + 2));

    final restored = DiagnosticLog();
    await CrashLog.restoreInto(restored);
    expect(restored.entries, hasLength(CrashLog.maxEntries));
    expect(restored.entries.first.message, contains('error 2 '));
    expect(restored.entries.first.message.length, lessThan(400));
  });

  test('an error that comes back is listed once, with its latest time',
      () async {
    await CrashLog.record('again', null);
    final prefs = await SharedPreferences.getInstance();
    final first = prefs.getStringList(CrashLog.storageKey)!.single;

    CrashLog.simulateRestart();
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await CrashLog.record('again', null);
    expect(prefs.getStringList(CrashLog.storageKey), hasLength(1));
    expect(prefs.getStringList(CrashLog.storageKey)!.single, isNot(first));
  });

  test('hides quoted, unlabelled and cookie values', () {
    final text = DiagnosticLog.sanitize(
      '{"password":"hunter 2","studentId":"9241"} 学号 924100001234 失败\n'
      'Cookie: a=1; CASTGC=TGT-99\nnext line 2026-12-25 200',
    );
    for (final secret in ['hunter', ' 2"', '9241', 'TGT-99']) {
      expect(text, isNot(contains(secret)));
    }
    expect(text, contains('next line 2026-12-25 200'));
  });

  test('a damaged record does not stop the app from starting', () async {
    SharedPreferences.setMockInitialValues({
      CrashLog.storageKey: ['{', '[]'],
    });
    final log = DiagnosticLog();
    await CrashLog.restoreInto(log);
    expect(log.entries, isEmpty);
    await CrashLog.record('next', null);
    await CrashLog.restoreInto(log);
    expect(log.entries, hasLength(1));
  });

  testWidgets('a failed start shows the reason and can be retried',
      (tester) async {
    var retries = 0;
    final retrying = Completer<void>();
    await tester.pumpWidget(
      StartupErrorApp(
        error: StateError('broken'),
        onRetry: () {
          retries++;
          return retrying.future;
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('应用没能启动'), findsOneWidget);
    expect(find.textContaining('broken'), findsOneWidget);

    await tester.tap(find.text('重试'));
    await tester.pump();
    await tester.tap(find.text('重试'));
    expect(retries, 1);

    retrying.complete();
    await tester.pumpAndSettle();
    await tester.tap(find.text('重试'));
    expect(retries, 2);
  });
}
