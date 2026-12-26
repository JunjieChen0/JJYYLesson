/// What to do with an address a [SchoolSite] page wants to open.
enum SchoolSiteNavigation {
  /// Belongs to the site; stays in the page.
  allow,

  /// The site's own address, but not encrypted.
  upgrade,

  /// The page asks for a sign-in, which the app does itself.
  signIn,

  /// The user signed out on the page.
  signOut,

  /// Another site; opened outside the page.
  external,

  /// Not a web address.
  block,
}

/// School systems that sign in through CAS and have no data interface.
enum SchoolSite {
  /// Lab courses.
  lab(
    origin: 'syjx.njust.edu.cn',
    casPath: '/casLogin.aspx',
    homePath: '/student/xsDefault.aspx',
    browserPath: '/casLogin.aspx',
    signInPaths: {'/login.aspx', '/index.aspx'},
  ),

  /// Innovation and entrepreneurship training projects.
  innovation(
    origin: 'bqw.njust.edu.cn:81',
    casPath: '/About/UnifiedAuthenticationLogin',
    homePath: '/System/Home/Index',
    // Signing in takes a second step, which this page does by itself.
    browserPath: '/CXCY/NJUST',
    signInPaths: {'/cxcy', '/cxcy/', '/cxcy/njust'},
  );

  const SchoolSite({
    required this.origin,
    required this.casPath,
    required this.homePath,
    required this.browserPath,
    required this.signInPaths,
  });

  /// Host, with the port if it is not the usual one.
  final String origin;

  /// Where CAS returns to with a ticket.
  final String casPath;

  /// The first page after signing in.
  final String homePath;

  /// Where a browser signs in.
  final String browserPath;

  /// Pages shown to somebody who is not signed in, in lower case.
  final Set<String> signInPaths;

  static const String _idsHost = 'ids.njust.edu.cn';

  Uri get root => Uri.parse('https://$origin/');

  Uri get browserUri => root.resolve(browserPath);

  /// The service has to be spelled the way the site itself does, unencrypted,
  /// or the site rejects the ticket.
  Uri get casUri => Uri.parse(
        'https://$_idsHost/authserver/login'
        '?service=${Uri.encodeComponent('http://$origin$casPath')}',
      );

  bool isHome(Uri uri) =>
      uri.host == root.host &&
      uri.path.toLowerCase() == homePath.toLowerCase();

  /// Whether the page fell back to a login form.
  bool needsSignIn(Uri uri) =>
      uri.host == _idsHost ||
      (uri.host == root.host && signInPaths.contains(uri.path.toLowerCase()));

  SchoolSiteNavigation decide(Uri uri) {
    if (uri.scheme != 'https' && uri.scheme != 'http') {
      return SchoolSiteNavigation.block;
    }
    if (uri.host == _idsHost) {
      return uri.path.endsWith('/logout')
          ? SchoolSiteNavigation.signOut
          : SchoolSiteNavigation.signIn;
    }
    if (uri.host != root.host) return SchoolSiteNavigation.external;
    if (uri.path.toLowerCase().contains('/logout')) {
      return SchoolSiteNavigation.signOut;
    }
    return uri.scheme == 'https'
        ? SchoolSiteNavigation.allow
        : SchoolSiteNavigation.upgrade;
  }
}
