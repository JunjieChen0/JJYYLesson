import 'package:html/dom.dart';

import '../l10n/l10n.dart';
import 'njust_session.dart';
import 'school_site.dart';
import 'session_cookie_jar.dart';

/// Something a school system answered, in words for the user.
class SchoolSiteException implements Exception {
  const SchoolSiteException(this.message);

  SchoolSiteException.pageChanged() : this(appL10n.schoolSitePageChanged);

  final String message;

  @override
  String toString() => message;
}

/// Part of a longer list.
class SitePage<T> {
  const SitePage(this.items, {this.next});

  final List<T> items;

  /// Loads the following part; null at the end.
  final Future<SitePage<T>> Function()? next;
}

/// Reads the pages of a [SchoolSite], signing in through CAS when needed.
///
/// Belongs to one signed-in account; make a new one for another account.
abstract class SchoolSiteClient {
  SchoolSiteClient(this.session, this.site);

  final NjustSession session;
  final SchoolSite site;

  Uri? _home;
  Future<Uri>? _signingIn;

  /// The page the site shows after signing in. Signs in the first time, or
  /// always with [renew].
  Future<Uri> open({bool renew = false}) async {
    if (!renew && _signingIn == null) {
      if (_home case final home?) return home;
    }
    return _signingIn ??= signIn().then((home) => _home = home).whenComplete(
          () => _signingIn = null,
        );
  }

  /// Passes CAS and returns the address of the first page.
  Future<Uri> signIn() async {
    final entered = await session.getResponse(site.casUri, bypassWebVpn: true);
    _checkErrorPage(entered);
    checkStatus(entered.response.statusCode);
    if (entered.finalUri.host != site.root.host) {
      throw IdsLoginException(appL10n.panSignInExpired);
    }
    return entered.finalUri;
  }

  /// Whether the site answered with its login form instead of the page.
  bool isSignedOut(HttpFetchResult result);

  /// The page [address] names, given the first page.
  Future<String> fetch(
    Uri Function(Uri home) address, {
    Map<String, String>? form,
  }) async =>
      (await fetchResult(address, form: form)).response.body;

  /// Like [fetch], but also tells where the site went.
  Future<HttpFetchResult> fetchResult(
    Uri Function(Uri home) address, {
    Map<String, String>? form,
  }) async {
    final known = _home;
    var home = await open();
    final result = await _tryFetch(address(home), form);
    if (result != null) return result;
    if (identical(home, known) || !identical(home, _home)) {
      // Another request may have signed in again in the meantime; doing it once
      // more would end that sign-in.
      home = await open(renew: identical(_home, home));
      final again = await _tryFetch(address(home), form);
      if (again != null) return again;
    }
    if (identical(_home, home)) _home = null;
    throw SchoolSiteException(appL10n.schoolSiteOpenFailed);
  }

  Future<HttpFetchResult?> _tryFetch(
    Uri uri,
    Map<String, String>? form,
  ) async {
    final result = form == null
        ? await session.getResponse(uri, bypassWebVpn: true)
        : await session.postFormResponse(uri, form, bypassWebVpn: true);
    _checkErrorPage(result);
    if (isSignedOut(result)) return null;
    checkStatus(result.response.statusCode);
    return result;
  }

  /// What a web page needs to be signed in as well.
  Iterable<StoredCookie> get cookies => session.cookieJar.cookies
      .where((cookie) => cookie.matches(site.root.replace(path: cookie.path)));

  static void _checkErrorPage(HttpFetchResult result) {
    if (result.errorPageStatus case final status?) checkStatus(status);
  }

  static void checkStatus(int status) {
    if (status != 200) {
      throw SchoolSiteException(appL10n.schoolSiteHttpError(status));
    }
  }

  /// What the form on a page sends, apart from its buttons.
  static Map<String, String> formOf(Document document) => {
        for (final input in document.querySelectorAll(
          'input[type="hidden"], input[type="text"]',
        ))
          ?input.attributes['name']: input.attributes['value'] ?? '',
        for (final select in document.querySelectorAll('select'))
          ?select.attributes['name']: ?_selected(select)?.attributes['value'],
      };

  static Element? _selected(Element select) {
    final options = select.querySelectorAll('option');
    for (final option in options) {
      if (option.attributes.containsKey('selected')) return option;
    }
    return options.firstOrNull;
  }

  static String textOf(Node? node) =>
      (node?.text ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
}
