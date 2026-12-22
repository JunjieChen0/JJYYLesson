import 'dart:convert';

import 'package:http/http.dart' as http;

import '../l10n/l10n.dart';
import '../models/course_category_catalog.dart';
import '../models/schedule_result.dart';
import 'njust_jwc_service.dart';
import 'njust_session.dart';
import 'sync_merge_policy.dart';

/// Imports JWC pages captured by the iOS shortcut (`assets/ios_import.js`).
///
/// Browsers cannot read the JWC site from another origin, so the shortcut
/// captures the raw pages there and this service replays them to the regular
/// [NjustJwcService]. Nothing is requested from the network.
class SafariImportService {
  const SafariImportService._();

  static const String scriptAsset = 'assets/ios_import.js';
  static const int _version = 1;
  static const String _failurePrefix = 'JJYY导入失败：';

  /// Throws a [FormatException] with a user-facing message when [text] is not
  /// a usable capture.
  static Future<ScheduleResult> readSchedule(
    String text, {
    required ScheduleResult previous,
    CourseCategoryCatalog? catalog,
  }) async {
    final (:pages, :capturedAt) = _decode(text);
    final session = NjustSession(client: _ReplayClient(pages));
    final jwc = NjustJwcService(session);
    try {
      final fetched = await jwc.fetchSchedule(catalog: catalog);
      if (fetched.courses.isEmpty) throw FormatException(appL10n.vmSched0);
      return SyncMergePolicy.applySemesterStartDate(
        previous: previous,
        fetched: fetched,
        jxzlStart:
            await jwc.fetchSemesterStartDateFromJxzl(semester: fetched.semester),
        accountChanged: false,
      ).copyWith(syncedAt: capturedAt);
    } on IdsLoginException {
      throw FormatException(appL10n.webImportNotLoggedIn);
    }
  }

  static ({Map<String, String> pages, DateTime? capturedAt}) _decode(
    String text,
  ) {
    final trimmed = text.trim();
    if (trimmed.startsWith(_failurePrefix)) {
      throw FormatException(trimmed.substring(_failurePrefix.length));
    }
    Object? data;
    try {
      data = jsonDecode(trimmed);
    } on FormatException {
      data = null;
    }
    if (data
        case {'jjyyImport': _version, 'pages': final Map<String, Object?> pages}
        when pages['schedule'] is String) {
      return (
        pages: {
          for (final MapEntry(:key, :value) in pages.entries)
            if (value is String) key: value,
        },
        capturedAt: DateTime.tryParse('${data['capturedAt']}')?.toLocal(),
      );
    }
    throw FormatException(appL10n.webImportInvalid);
  }
}

class _ReplayClient extends http.BaseClient {
  _ReplayClient(this._pages);

  final Map<String, String> _pages;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final page = _pages[_keyFor(request)];
    return http.StreamedResponse(
      Stream.value(utf8.encode(page ?? '')),
      page == null ? 404 : 200,
      headers: {'content-type': 'text/html;charset=UTF-8'},
      request: request,
    );
  }

  static String? _keyFor(http.BaseRequest request) {
    final path = request.url.path;
    if (path == NjustJwcService.jxzlUri.path) return 'calendar';
    if (path != NjustJwcService.scheduleUri.path) return null;
    final body = request is http.Request ? request.body : '';
    return 'schedule${Uri.splitQueryString(body)['pageIndex'] ?? ''}';
  }
}
