import 'package:flutter/foundation.dart';

import '../l10n/l10n.dart';
import 'njust_session.dart';
import 'student_affairs_client.dart';

/// What to do with an address the student affairs page wants to open.
enum StudentAffairsNavigation {
  /// Belongs to the school; stays in the page.
  allow,

  /// The page asks for a sign-in, which the app does itself.
  signIn,

  /// The user signed out on the page.
  signOut,

  /// Not a school site, or not encrypted; opened outside the page.
  external,

  /// Not a web address.
  block,
}

/// Signs in to the student affairs system (xg.njust.edu.cn) through the
/// existing CAS session.
class StudentAffairsService {
  const StudentAffairsService(this.session);

  final NjustSession session;

  static const String host = 'xg.njust.edu.cn';
  static const String _idsHost = 'ids.njust.edu.cn';

  /// Goes through CAS. The site's own login form has separate passwords.
  static final Uri entryUri = Uri.parse('https://$host/sso');

  static final Uri _casUri = Uri.parse(
    'https://$_idsHost/authserver/login'
    '?service=${Uri.encodeComponent('$entryUri')}',
  );

  /// Pages from which back leaves the system. Going further back would replay
  /// a used sign-in ticket.
  static const Set<String> _firstPages = {'', '/', '/dashboard', '/sso', '/login'};

  static const String mobileRoot = 'https://$host/mobile';

  /// Mobile pages that ask for a sign-in.
  static const Set<String> _mobileSignInPages = {
    '/mobile', '/mobile/', '/mobile/sso', //
  };

  /// The school's own overview, which the app replaces.
  static bool isMobileHall(Uri uri) =>
      uri.host == host && uri.path.startsWith('/mobile/stuhall');

  /// Returns the address that signs the page in. It holds a one-time ticket,
  /// so it must not be shown or logged.
  Future<Uri> createSignedInUri() async {
    final result = await session.getResponse(_casUri, bypassWebVpn: true);
    if (result.errorPageStatus case final status?) {
      throw XgApiException(appL10n.schoolSiteHttpError(status));
    }
    final uri = result.finalUri;
    final ticket = uri.queryParameters['ticket'];
    if (uri.scheme != 'https' ||
        uri.host != host ||
        ticket == null ||
        ticket.isEmpty) {
      session.log.warn('XG', '未取得学工登录票据，需要重新登录统一认证');
      throw IdsLoginException(appL10n.panSignInExpired);
    }
    return uri;
  }

  static bool isFirstPage(Uri uri) =>
      uri.host == host && _firstPages.contains(uri.path);

  /// Whether the page fell back to a login form.
  static bool needsSignIn(Uri uri) =>
      uri.host == _idsHost ||
      (uri.host == host &&
          (uri.path == '/login' || _mobileSignInPages.contains(uri.path)));

  @visibleForTesting
  static bool isSchoolHost(String host) =>
      host == 'njust.edu.cn' || host.endsWith('.njust.edu.cn');

  static StudentAffairsNavigation decide(Uri uri) {
    if (uri.scheme != 'https' && uri.scheme != 'http') {
      return StudentAffairsNavigation.block;
    }
    if (uri.host == _idsHost && uri.path.endsWith('/logout')) {
      return StudentAffairsNavigation.signOut;
    }
    if (needsSignIn(uri)) return StudentAffairsNavigation.signIn;
    return uri.scheme == 'https' && isSchoolHost(uri.host)
        ? StudentAffairsNavigation.allow
        : StudentAffairsNavigation.external;
  }
}
