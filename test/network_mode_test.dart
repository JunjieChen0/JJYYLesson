import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:njust_schedule/app/app_scope.dart';
import 'package:njust_schedule/models/app_settings.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/views/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  /// Answers only for the hosts in [up], and remembers the probes.
  ({http.Client client, List<String> probes}) network(Set<String> up) {
    final probes = <String>[];
    return (
      probes: probes,
      client: MockClient((request) async {
        if (request.method == 'HEAD') probes.add(request.url.host);
        if (!up.contains(request.url.host)) {
          throw http.ClientException('unreachable');
        }
        return http.Response('', 302, headers: {'location': '/login'});
      }),
    );
  }

  const direct = 'bkjw.njust.edu.cn';
  const webVpn = 'webvpn.njust.edu.cn';

  test('the choice is kept, and the old switch is understood', () {
    for (final mode in NetworkMode.values) {
      final json = AppSettings(networkMode: mode).toJson();
      expect(AppSettings.fromJson(json).networkMode, mode);
      expect(json['useWebVpn'], mode == NetworkMode.webVpn);
    }
    expect(
      AppSettings.fromJson({'useWebVpn': true}).networkMode,
      NetworkMode.webVpn,
    );
    expect(
      AppSettings.fromJson({'useWebVpn': false}).networkMode,
      NetworkMode.auto,
    );
  });

  test('WebVPN is needed only when it works and the direct way does not',
      () async {
    for (final (up, needed) in [
      ({direct, webVpn}, false),
      ({direct}, false),
      ({webVpn}, true),
      (<String>{}, null),
    ]) {
      final net = network(up);
      expect(
        await NjustSession(client: net.client).needsWebVpn(),
        needed,
        reason: '$up',
      );
      expect(net.probes.first, direct);
    }
  });

  group('actions', () {
    Future<AppController> start(http.Client client, NetworkMode mode) async {
      final controller = await AppController.create(
        loadAssets: false,
        session: NjustSession(client: client),
      );
      addTearDown(controller.dispose);
      await controller.settingsViewModel.update(
        controller.settingsViewModel.settings.copyWith(networkMode: mode),
      );
      return controller;
    }

    Future<bool> usesWebVpn(AppController controller) =>
        controller.loginViewModel
            .runWithAutoRelogin(() async => controller.session.useWebVpn);

    test('a fixed route is not checked', () async {
      final net = network({webVpn});
      final controller = await start(net.client, NetworkMode.direct);
      expect(await usesWebVpn(controller), isFalse);
      await controller.settingsViewModel.update(
        controller.settingsViewModel.settings
            .copyWith(networkMode: NetworkMode.webVpn),
      );
      expect(net.probes, isEmpty);
    });

    test('automatic looks once and again after a failure', () async {
      final up = {direct, webVpn};
      final net = network(up);
      final controller = await start(net.client, NetworkMode.auto);
      expect(await usesWebVpn(controller), isFalse);
      expect(await usesWebVpn(controller), isFalse);
      expect(net.probes, [direct]);

      up.remove(direct);
      await expectLater(
        controller.loginViewModel.runWithAutoRelogin<void>(
          () async => throw http.ClientException('gone'),
        ),
        throwsA(isA<http.ClientException>()),
      );
      expect(await usesWebVpn(controller), isTrue);
      expect(net.probes, [direct, direct, webVpn]);
    });
  });

  group('automatic', () {
    /// WebVPN with its CAS login, and IDS; the JWC itself only when [isInside].
    late bool isInside;
    late bool isOnline;
    late List<Uri> seen;

    http.Client school() => MockClient((request) async {
          final uri = request.url;
          seen.add(uri);
          final cookies = request.headers['Cookie'] ?? '';
          http.Response go(String to, [String? cookie]) => http.Response(
                '',
                302,
                headers: {'location': to, 'set-cookie': ?cookie},
              );
          if (!isOnline || uri.host == direct && !isInside) {
            throw http.ClientException('unreachable');
          }
          if (uri.host == 'ids.njust.edu.cn') {
            return cookies.contains('CASTGC')
                ? go('${uri.queryParameters['service']}&ticket=ST-1')
                : http.Response('<title>login</title>', 200);
          }
          if (uri.host == webVpn) {
            if (uri.queryParameters.containsKey('ticket')) {
              return go('/', 'wengine=1; Path=/');
            }
            if (uri.path != '/login' && !cookies.contains('wengine')) {
              return go('/login');
            }
          }
          return http.Response('<html>${uri.path}</html>', 200);
        });

    Future<AppController> start() async {
      final controller = await AppController.create(
        loadAssets: false,
        session: NjustSession(client: school()),
      );
      addTearDown(controller.dispose);
      return controller;
    }

    setUp(() {
      isInside = false;
      isOnline = true;
      seen = [];
    });

    test('having no network at all decides nothing', () async {
      final controller = await start();
      final login = controller.loginViewModel;
      Future<bool> route() =>
          login.runWithAutoRelogin(() async => controller.session.useWebVpn);
      isOnline = false;
      expect(await route(), isFalse);
      isOnline = true;
      expect(await route(), isTrue);
    });

    test('a failed sync has the route looked at again', () async {
      isInside = true;
      final controller = await start();
      final login = controller.loginViewModel;
      await login.syncWithExistingSession();
      expect(controller.session.useWebVpn, isFalse);
      isInside = false;
      await login.syncWithExistingSession();
      await login.syncWithExistingSession();
      expect(controller.session.useWebVpn, isTrue);
    });

    test('is found before a WeChat login, which then keeps it', () async {
      final controller = await start();
      final login = controller.loginViewModel;
      expect((await login.createQrSession()).useWebVpn, isTrue);
      QrLoginRequest request(String service) => QrLoginRequest(
            uuid: 'u',
            loginUri: Uri.https(
              'ids.njust.edu.cn',
              '/authserver/login',
              {'service': service},
            ),
            fields: const {},
          );
      for (final (service, isWebVpn) in [
        ('https://webvpn.njust.edu.cn/login?cas_login=true', true),
        ('http://bkjw.njust.edu.cn/njlgdx/indexsso.jsp', false),
      ]) {
        final session =
            await login.createQrSession(resumed: request(service));
        expect(session.useWebVpn, isWebVpn);
      }
    });

    test('a proxy of the user goes first', () async {
      final controller = await start();
      final login = controller.loginViewModel;
      Future<bool> route() =>
          login.runWithAutoRelogin(() async => controller.session.useWebVpn);
      expect(await route(), isTrue);
      await controller.settingsViewModel.update(
        controller.settingsViewModel.settings
            .copyWith(proxyBaseUrl: 'https://proxy.example/'),
      );
      expect(await route(), isFalse);
    });

    test('the IDS ticket opens WebVPN, and is only sent to IDS', () async {
      final session = NjustSession(client: school())..useWebVpn = true;
      expect(await session.renewFromTicket(), isFalse);
      session.cookieJar.importRawCookieHeader(
        'CASTGC=TGT-1',
        domain: 'ids.njust.edu.cn',
      );
      expect(await session.renewFromTicket(), isTrue);
      final ids = Uri.https('ids.njust.edu.cn', '/authserver/login');
      expect(session.resolveTargetUri(ids), ids);
    });
  });

  testWidgets('the settings change the route and check both', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = await AppController.create(
      loadAssets: false,
      session: NjustSession(client: network({webVpn}).client),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: const MaterialApp(home: SettingsPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('network_mode_tile')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('检测两条线路'));
    await tester.pumpAndSettle();
    expect(find.text('直连：无响应'), findsOneWidget);
    expect(find.textContaining('WebVPN：可用'), findsOneWidget);
    await tester.tap(find.text('仅 WebVPN'));
    await tester.pumpAndSettle();
    expect(
      controller.settingsViewModel.settings.networkMode,
      NetworkMode.webVpn,
    );
    expect(tester.takeException(), isNull);
  });
}
