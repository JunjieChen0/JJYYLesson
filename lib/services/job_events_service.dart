import '../models/job_event.dart';
import 'campus_balance_service.dart';
import 'school_site_client.dart';

typedef JobEventList = ({int total, SitePage<JobEvent> page});

/// Job fairs and talks at the school, as its portal lists them. The job site
/// itself refuses programs.
class JobEventsService {
  JobEventsService(this.portal);

  final CampusBalanceService portal;

  static const _schoolCode = '10288';
  static const _pageSize = 20;

  Future<JobEventList> load(
    JobEventKind kind, {
    String keyword = '',
    int page = 1,
  }) async {
    final answer = await portal.postPortalJson(
      switch (kind) {
        JobEventKind.fair => '/web/wsjysc/lbxq/getZphPageList',
        JobEventKind.talk => '/web/wsjysc/lbxq/getXjhPageList',
      },
      {
        'size': _pageSize,
        'current': page,
        'xxdm': _schoolCode,
        if (keyword.isNotEmpty) 'keyword': keyword,
      },
    );
    if (answer
        case {
          'success': true,
          'result': {
            'total': final int total,
            'records': final List<dynamic> records,
          },
        }) {
      return (
        total: total,
        page: SitePage(
          [
            for (final record in records.whereType<Map<dynamic, dynamic>>())
              ?JobEvent.fromJson(kind, record),
          ],
          next: records.isEmpty || page * _pageSize >= total
              ? null
              : () async =>
                  (await load(kind, keyword: keyword, page: page + 1)).page,
        ),
      );
    }
    throw SchoolSiteException.pageChanged();
  }
}
