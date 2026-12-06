import 'package:http/http.dart' as http;

import 'network_error_stub.dart'
    if (dart.library.io) 'network_error_io.dart' as platform;

/// Whether [error] means the server could not be reached at all (no route,
/// DNS, refused, TLS handshake), as opposed to a bad or unexpected response.
///
/// Uses real type checks rather than `runtimeType` names, which break under
/// `--obfuscate` builds.
bool isNetworkUnreachableError(Object error) =>
    error is http.ClientException || platform.isIoNetworkError(error);
