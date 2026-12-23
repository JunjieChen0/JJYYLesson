import 'dart:js_interop';
import 'dart:js_interop_unsafe';

@JS('navigator')
external _Navigator get _navigator;

extension type _Navigator(JSObject _) implements JSObject {
  external JSPromise<JSAny?> share(_ShareData data);
}

extension type _ShareData._(JSObject _) implements JSObject {
  external factory _ShareData({String url});
}

/// Opens the system share sheet with [url]; false when there is none.
/// Must be called directly from a tap, or the browser refuses.
Future<bool> shareLinkInBrowser(String url) async {
  if (!_navigator.has('share')) return false;
  try {
    await _navigator.share(_ShareData(url: url)).toDart;
    return true;
  } catch (e) {
    // Closing the sheet is a choice, not a failure.
    return '$e'.contains('AbortError');
  }
}
