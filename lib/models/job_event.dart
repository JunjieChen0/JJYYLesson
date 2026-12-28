enum JobEventKind { fair, talk }

/// A job fair or a talk of an employer.
class JobEvent {
  const JobEvent({
    required this.kind,
    required this.id,
    required this.title,
    required this.date,
    required this.timeText,
    required this.place,
    this.startMinutes,
    this.contact = '',
  });

  /// Null for a row without a name or a date.
  static JobEvent? fromJson(JobEventKind kind, Map<dynamic, dynamic> json) {
    String text(String key) => '${json[key] ?? ''}'.trim();
    final isFair = kind == JobEventKind.fair;
    final id = text(isFair ? 'zphid' : 'xjhid');
    final title = text(isFair ? 'zphmc' : 'xjhmc');
    final startsAt = text(isFair ? 'jbkssj' : 'kssjd');
    final date = DateTime.tryParse(startsAt.split(' ').first);
    if (id.isEmpty || title.isEmpty || date == null) return null;
    final endsAt = text('jbjssj');
    return JobEvent(
      kind: kind,
      id: id,
      title: title,
      date: date,
      timeText: isFair
          ? [_clock(startsAt), _clock(endsAt)]
              .where((time) => time.isNotEmpty)
              .join('–')
          // Written by hand, with dashes and colons of every kind.
          : text('jssjd').replaceAll('：', ':'),
      place: text(isFair ? 'jbcd' : 'jbdd'),
      startMinutes: _minutes(startsAt),
      contact: isFair
          ? [text('lxr'), text('lxdh')]
              .where((part) => part.isNotEmpty)
              .join(' ')
          // The school hides most of it here.
          : '',
    );
  }

  final JobEventKind kind;
  final String id;
  final String title;

  /// The day, without the time.
  final DateTime date;
  final String timeText;
  final String place;

  /// Minutes after midnight, if the school's text says.
  final int? startMinutes;
  final String contact;

  DateTime get startsAt => date.add(Duration(minutes: startMinutes ?? 0));

  /// Everything else about it is only there.
  Uri get uri => Uri.https(
        'njust.91job.org.cn',
        kind == JobEventKind.fair
            ? '/sub-station/recruitmentDetail'
            : '/sub-station/lectureDetail',
        {
          kind == JobEventKind.fair ? 'zphid' : 'xjhid': id,
          'xxdm': '10288',
        },
      );

  static final _time = RegExp(r'\s(\d{1,2})[:：](\d{2})');

  static int? _minutes(String text) {
    final match = _time.firstMatch(text);
    if (match == null) return null;
    final hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    return hour > 23 || minute > 59 ? null : hour * 60 + minute;
  }

  static String _clock(String text) {
    final match = _time.firstMatch(text);
    return match == null
        ? ''
        : '${match.group(1)!.padLeft(2, '0')}:${match.group(2)}';
  }
}
