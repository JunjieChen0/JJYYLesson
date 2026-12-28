import '../l10n/l10n.dart';
import '../models/consulting.dart';
import '../models/site_option.dart';
import 'njust_ehall_service.dart';
import 'school_site_client.dart';

typedef ConsultingList = ({int total, SitePage<ConsultingQuestion> page});

/// Questions of students and staff to the offices of the school
/// (师生服务平台, `zxzxapp`).
class ConsultingService {
  ConsultingService(this.ehall);

  final NjustEhallService ehall;

  static final Uri siteUri = Uri.parse(
    'https://ehall.njust.edu.cn/publicappnew/sys/zxzxapp/index.do'
    '?THEME=magenta',
  );
  static const _pageSize = 20;

  Future<void>? _opening;
  List<SiteOption>? _zones;

  static Uri _uri(String path) =>
      Uri.https(siteUri.host, '/publicappnew/sys/zxzxapp/$path.do');

  Future<dynamic> _post(
    String path, [
    Map<String, String> fields = const {},
  ]) async {
    try {
      await (_opening ??= ehall.openApp(siteUri));
      return await ehall.postJson(_uri(path), fields, refererUri: siteUri);
    } catch (_) {
      // The session may have ended; the next request starts a new one.
      _opening = null;
      rethrow;
    }
  }

  /// The offices that can be asked.
  Future<List<SiteOption>> loadZones({bool renew = false}) async {
    if (_zones case final zones? when !renew) return zones;
    return _zones = [
      for (final zone in _rows(await _post('consult/queryConsultZoneByUser')))
        if (zone case {'WID': final Object id, 'ZXQMC': final Object name})
          SiteOption('$id', '$name'),
    ];
  }

  Future<ConsultingList> loadQuestions(
    ConsultingFilter filter, {
    int page = 1,
  }) =>
      _loadList(
        'consult/queryConsultingList',
        {
          'consultZone': filter.zone,
          'consultType': filter.type,
          'consultState': filter.state,
          'search': filter.search,
          'isFinalReply': consultingAll,
        },
        page,
      );

  /// What the user asked.
  Future<ConsultingList> loadMine({int page = 1}) => _loadList(
        'consult/queryMyConsultingList',
        // Here 0 stands for all of them.
        {'consultType': consultingAll, 'consultState': '0', 'search': ''},
        page,
      );

  Future<ConsultingList> _loadList(
    String path,
    Map<String, String> fields,
    int page,
  ) async {
    final answer = await _post(
      path,
      {...fields, 'pageNumber': '$page', 'pageSize': '$_pageSize'},
    );
    final total = switch (answer) {
      {'total': final Object total} => int.tryParse('$total'),
      _ => null,
    };
    if (total == null) throw SchoolSiteException.pageChanged();
    final rows = _rows(answer);
    return (
      total: total,
      page: SitePage(
        [for (final row in rows) ConsultingQuestion.fromJson(row)],
        next: rows.isEmpty || page * _pageSize >= total
            ? null
            : () async => (await _loadList(path, fields, page + 1)).page,
      ),
    );
  }

  /// The rules to agree to. Fails when the school has a warning for the user,
  /// which has to be confirmed on its own page first.
  Future<ConsultingRules> prepareAsking(String studentId) async {
    final warnings = await _post(
      'modules/consultingList/cxyhxsfywcldjg',
      {'WARNING_PERSON': studentId},
    );
    if (_modelRows(warnings, 'cxyhxsfywcldjg').isNotEmpty) {
      throw SchoolSiteException(appL10n.consultingWarned);
    }
    const query = 'T_IT_ZXZX_REMIND_SET_QUERY';
    final rules = _modelRows(await _post('modules/consultingList/$query'), query)
        .firstOrNull;
    return (
      html: '${rules?['CONTENT'] ?? ''}',
      seconds: int.tryParse('${rules?['READ_TIME']}') ?? 0,
    );
  }

  /// Makes sure that the school answers, so that [ask] needs no second try.
  /// Returns the name to ask with.
  Future<String> prepareSending() async {
    _opening = null;
    await ehall.openApp(siteUri);
    final name = await ehall.fetchUserName(refererUri: siteUri);
    if (name.isEmpty) throw SchoolSiteException.pageChanged();
    return name;
  }

  /// Sends [draft] once. Null when the school may have it although it did not
  /// say so.
  Future<({bool isAccepted, String message})?> ask(
    ConsultingDraft draft, {
    required String userName,
  }) async {
    final answer = await ehall.postOnce(
      _uri('consult/saveConsultInfo'),
      draft.toFields(userName: userName),
      refererUri: siteUri,
    );
    return switch (answer) {
      (status: 200, json: {'success': true}) => (isAccepted: true, message: ''),
      (status: 200, json: {'success': false} && final Map<dynamic, dynamic> json) =>
        (isAccepted: false, message: '${json['msg'] ?? ''}'),
      (status: != 200, json: _) => (isAccepted: false, message: ''),
      _ => null,
    };
  }

  static List<Map<dynamic, dynamic>> _rows(Object? answer) => switch (answer) {
        {'list': final List<dynamic> rows} =>
          rows.whereType<Map<dynamic, dynamic>>().toList(),
        {'list': null} => const [],
        _ => throw SchoolSiteException.pageChanged(),
      };

  static List<Map<dynamic, dynamic>> _modelRows(Object? answer, String name) {
    if (answer case {'datas': final Map<dynamic, dynamic> data}) {
      if (data[name] case {'rows': final List<dynamic> rows}) {
        return rows.whereType<Map<dynamic, dynamic>>().toList();
      }
    }
    throw SchoolSiteException.pageChanged();
  }
}
