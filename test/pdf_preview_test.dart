import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:njust_schedule/services/pan_download_service.dart';
import 'package:njust_schedule/services/pdf_preview_service.dart';
import 'package:path/path.dart' as p;

const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  late Directory cache;
  late List<MethodCall> calls;
  var isDamaged = false;
  var sizes = <double>[];

  setUp(() {
    cache = Directory.systemTemp.createTempSync('pdf_test');
    calls = [];
    isDamaged = false;
    sizes = [600, 800, 800, 600];
    messenger.setMockMethodCallHandler(_pathProvider, (_) async => cache.path);
    messenger.setMockMethodCallHandler(PdfPreviewService.channel, (call) async {
      calls.add(call);
      if (isDamaged) throw PlatformException(code: 'PDF_FAILED');
      return call.method == 'open'
          ? sizes
          : Uint8List.fromList([1, 2]);
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(_pathProvider, null);
    messenger.setMockMethodCallHandler(PdfPreviewService.channel, null);
    cache.deleteSync(recursive: true);
  });

  PdfPreviewService serviceFor({
    String type = 'application/pdf',
    Stream<List<int>>? body,
  }) =>
      PdfPreviewService(
        createClient: () => MockClient.streaming(
          (_, _) async => http.StreamedResponse(
            body ?? Stream.value('%PDF'.codeUnits),
            200,
            headers: {'content-type': type},
          ),
        ),
      );

  Future<PdfFile> load(PdfPreviewService service) => service.load(
        createRequest: () async =>
            http.Request('GET', Uri.parse('https://syjx.njust.edu.cn/f.pdf')),
        onProgress: (_, _) {},
      );

  List<String> files() => [
        for (final entry in cache.listSync(recursive: true))
          if (entry is File) p.normalize(entry.path),
      ];

  test('fetches the file, draws pages and deletes it when closed', () async {
    final service = serviceFor();
    final file = await load(service);
    expect(file.pages, const [Size(600, 800), Size(800, 600)]);
    expect(File(file.path).readAsStringSync(), '%PDF');
    expect(await service.render(file, 1, 900), [1, 2]);
    expect(calls.last.arguments, {'path': file.path, 'page': 1, 'width': 900});
    await service.close();
    expect(files(), isEmpty);
  });

  test('closing one preview leaves the next one alone', () async {
    final first = serviceFor();
    await load(first);
    final second = serviceFor();
    final file = await load(second);
    await first.close();
    expect(files(), [p.normalize(file.path)]);
    await second.close();
    expect(files(), isEmpty);
  });

  test('a leftover of an earlier run is cleared', () async {
    File('${cache.path}/pdf_preview/9/preview.pdf').createSync(recursive: true);
    final service = serviceFor();
    final file = await load(service);
    expect(files(), [p.normalize(file.path)]);
    await service.close();
  });

  test('closing while loading leaves nothing', () async {
    final body = StreamController<List<int>>();
    final service = serviceFor(body: body.stream);
    final loading = load(service);
    unawaited(expectLater(loading, throwsA(isA<PanDownloadException>())));
    body.add([1]);
    await pumpEventQueue();
    await service.close();
    body.add([2]);
    await body.close();
    await loading.then((_) {}, onError: (_) {});
    expect(files(), isEmpty);
  });

  test('closing before the start does not ask for the file', () async {
    final service = serviceFor();
    var hasAsked = false;
    await service.close();
    await expectLater(
      service.load(
        createRequest: () async {
          hasAsked = true;
          return http.Request('GET', Uri.parse('https://syjx.njust.edu.cn'));
        },
        onProgress: (_, _) {},
      ),
      throwsA(isA<PanDownloadException>()),
    );
    expect(hasAsked, isFalse);
  });

  test('a file without real pages cannot be shown', () async {
    for (final odd in [
      <double>[],
      [600.0, 800.0, 0.0, 800.0],
    ]) {
      sizes = odd;
      await expectLater(
        load(serviceFor()),
        throwsA(isA<PdfUnreadableException>()),
      );
    }
    expect(files(), isEmpty);
  });

  test('a damaged file and a web page are told apart', () async {
    isDamaged = true;
    final damaged = serviceFor();
    await expectLater(load(damaged), throwsA(isA<PdfUnreadableException>()));
    await damaged.close();
    final page = serviceFor(type: 'text/html; charset=utf-8');
    await expectLater(load(page), throwsA(isA<PanDownloadException>()));
    await page.close();
  });
}
