import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:njust_schedule/services/pan_download_service.dart';

const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');
const _attachment = {'content-disposition': 'attachment'};

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  late Directory cache;
  String? savedText;
  String? savedName;
  Object? saveError;

  setUp(() {
    cache = Directory.systemTemp.createTempSync('pan_test');
    savedText = savedName = null;
    saveError = null;
    messenger.setMockMethodCallHandler(_pathProvider, (_) async => cache.path);
    messenger.setMockMethodCallHandler(PanDownloadService.channel,
        (call) async {
      if (saveError case final error?) throw error;
      final args = call.arguments as Map;
      savedText = File(args['path'] as String).readAsStringSync();
      savedName = args['fileName'] as String;
      return {
        'uri': 'content://x/1',
        'mimeType': 'text/plain',
        'location': 'Download/JJYY课表/$savedName',
      };
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(_pathProvider, null);
    messenger.setMockMethodCallHandler(PanDownloadService.channel, null);
    cache.deleteSync(recursive: true);
  });

  PanDownloadService serviceFor(
    Stream<List<int>> body, {
    int? length,
    Map<String, String> headers = _attachment,
  }) =>
      PanDownloadService(
        createClient: () => MockClient.streaming(
          (_, _) async => http.StreamedResponse(
            body,
            200,
            contentLength: length,
            headers: headers,
          ),
        ),
      );

  Future<SavedPanFile> run(
    PanDownloadService service, {
    String name = 'a/b.txt',
    void Function(int, int?)? onProgress,
  }) =>
      service.download(
        createRequest: () async =>
            http.Request('GET', Uri.parse('http://pan.njust.edu.cn/f')),
        fileName: name,
        onProgress: onProgress ?? (_, _) {},
      );

  Matcher failsWith(PanDownloadFailure failure) => throwsA(
        isA<PanDownloadException>()
            .having((e) => e.failure, 'failure', failure),
      );

  void expectNoLeftovers() => expect(
        cache.listSync(recursive: true).whereType<File>(),
        isEmpty,
      );

  test('saves the streamed file under a safe name and cleans up', () async {
    final progress = <int>[];
    final saved = await run(
      serviceFor(
        Stream.fromIterable([utf8.encode('hel'), utf8.encode('lo')]),
        length: 5,
      ),
      onProgress: (received, _) => progress.add(received),
    );
    expect(savedText, 'hello');
    expect(savedName, 'a_b.txt');
    expect(saved.location, 'Download/JJYY课表/a_b.txt');
    expect(progress, [3, 5]);
    expectNoLeftovers();
  });

  test('a shortened file is reported and not saved', () async {
    final service = serviceFor(Stream.value([1, 2]), length: 5);
    await expectLater(run(service), failsWith(PanDownloadFailure.incomplete));
    expect(savedName, isNull);
    expect(service.isActive, isFalse);
    expectNoLeftovers();
  });

  test('a plain file is only saved where that is expected', () async {
    PanDownloadService service({required bool isExpected, String? type}) =>
        PanDownloadService(
          acceptsPlainFiles: isExpected,
          createClient: () => MockClient.streaming(
            (_, _) async => http.StreamedResponse(
              Stream.value(utf8.encode('hello')),
              200,
              headers: {'content-type': type ?? 'application/pdf'},
            ),
          ),
        );
    await expectLater(
      run(service(isExpected: false)),
      failsWith(PanDownloadFailure.refused),
    );
    await expectLater(
      run(service(isExpected: true, type: 'Text/HTML; charset=utf-8')),
      failsWith(PanDownloadFailure.refused),
    );
    expect(savedName, isNull);
    await run(service(isExpected: true));
    expect(savedText, 'hello');
    expectNoLeftovers();
  });

  test('two downloads do not disturb each other', () async {
    final slow = StreamController<List<int>>();
    final first = run(serviceFor(slow.stream), name: 'a.txt');
    slow.add(utf8.encode('one'));
    await pumpEventQueue(times: 200);
    await run(serviceFor(Stream.value(utf8.encode('two'))), name: 'b.txt');
    expect((savedName, savedText), ('b.txt', 'two'));
    await slow.close();
    await first;
    expect((savedName, savedText), ('a.txt', 'one'));
    expectNoLeftovers();
  });

  test('an error message is not saved as a file', () async {
    final service = serviceFor(
      Stream.value(utf8.encode('{"Code":403001,"DisplayMsg":"拒绝访问"}')),
      headers: const {'content-type': 'application/json'},
    );
    await expectLater(
      run(service),
      throwsA(
        isA<PanDownloadException>()
            .having((e) => e.failure, 'failure', PanDownloadFailure.refused)
            .having((e) => e.serverMessage, 'message', '拒绝访问'),
      ),
    );
    expect(savedName, isNull);
  });

  test('cancelling stops the download and allows another one', () async {
    final body = StreamController<List<int>>();
    final service = serviceFor(body.stream);
    final started = Completer<void>();
    final result = run(
      service,
      onProgress: (_, _) {
        if (!started.isCompleted) started.complete();
      },
    );
    final expectation =
        expectLater(result, failsWith(PanDownloadFailure.cancelled));
    body.add([1]);
    await started.future;
    service.cancel();
    body.add([2]);
    await expectation;
    expect(service.isActive, isFalse);
    expect(savedName, isNull);
    expectNoLeftovers();
  });

  test('a dropped connection is not saved', () async {
    final service = serviceFor(
      Stream<List<int>>.error(http.ClientException('reset')),
    );
    await expectLater(run(service), throwsA(isA<http.ClientException>()));
    expect(savedName, isNull);
    expectNoLeftovers();
  });

  test('a failed save is reported', () async {
    saveError = PlatformException(code: 'SAVE_FAILED');
    await expectLater(
      run(serviceFor(Stream.value([1]))),
      failsWith(PanDownloadFailure.saveFailed),
    );
    expectNoLeftovers();
  });

  test('file names stay inside the folder and within length limits', () {
    String safe(String name) => PanDownloadService.safeFileName(name);
    expect(safe('../../etc/passwd'), isNot(contains('/')));
    expect(safe('..'), 'file');
    expect(safe('实验报告.docx'), '实验报告.docx');
    final long = safe('${'😀' * 100}.pdf');
    expect(long, endsWith('.pdf'));
    expect(utf8.encode(long).length, lessThan(250));
  });
}
