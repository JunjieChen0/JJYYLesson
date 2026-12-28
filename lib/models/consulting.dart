import 'site_option.dart';

/// What a question to the school is about. The ids are the school's own.
enum ConsultingType {
  question('ac4557d1b2cf453ea90ed8e6e67aee1d', '咨询'),
  suggestion('f7f328cf2c434cf78ce1f6b2c667fbc2', '建议'),
  praise('b12803543a4147248957284cbd6b2279', '表扬'),
  complaint('5e2a601a9d5642e2a56875b4ac6e9845', '投诉');

  const ConsultingType(this.id, this.schoolLabel);

  final String id;
  final String schoolLabel;
}

/// Which questions to list.
typedef ConsultingFilter = ({
  String zone,
  String type,
  String state,
  String search,
});

/// Stands for “no choice” in every part of a [ConsultingFilter].
const consultingAll = 'ALL';
const consultingUnanswered = '0';
const consultingAnswered = '1';

/// A question someone asked the school, and what it answered.
///
/// The school also sends the name, the student number and the phone number of
/// whoever asked. They are left out here on purpose, so that they are neither
/// shown nor kept.
class ConsultingQuestion {
  const ConsultingQuestion({
    required this.id,
    required this.title,
    required this.zone,
    required this.type,
    required this.askedAt,
    required this.html,
    this.wishHtml = '',
    this.firstReplyHtml = '',
    this.replyHtml = '',
    this.repliedAt = '',
    this.isAnswered = false,
    this.photoToken = '',
  });

  factory ConsultingQuestion.fromJson(Map<dynamic, dynamic> json) {
    String text(String key) => switch (json[key]) {
          null => '',
          final Object value => '$value'.trim(),
        };
    final finalReplyAt = text('HFSJFINAL');
    return ConsultingQuestion(
      id: text('WID'),
      title: text('ZXBT'),
      zone: text('ZXQMC'),
      type: text('ZXLX'),
      askedAt: _toMinute(text('TWSJ')),
      html: text('WT'),
      wishHtml: text('HOW_TODO'),
      firstReplyHtml: text('HFONE'),
      replyHtml: text('HFFINAL'),
      repliedAt:
          _toMinute(finalReplyAt.isEmpty ? text('HFSJ') : finalReplyAt),
      isAnswered: text('ZT') != consultingUnanswered,
      photoToken: text('TP'),
    );
  }

  final String id;
  final String title;

  /// The part of the school that was asked.
  final String zone;
  final String type;
  final String askedAt;
  final String html;

  /// What whoever complained would like to happen.
  final String wishHtml;
  final String firstReplyHtml;
  final String replyHtml;
  final String repliedAt;
  final bool isAnswered;
  final String photoToken;

  static String _toMinute(String time) =>
      time.length > 16 ? time.substring(0, 16) : time;
}

/// The rules to read before asking.
typedef ConsultingRules = ({String html, int seconds});

/// A question that has not been sent yet.
class ConsultingDraft {
  const ConsultingDraft({
    required this.title,
    required this.zone,
    required this.type,
    required this.text,
    required this.wish,
    required this.phone,
    required this.wantsNotice,
  });

  final String title;
  final SiteOption zone;
  final ConsultingType type;
  final String text;

  /// Only asked for with a complaint.
  final String wish;
  final String phone;
  final bool wantsNotice;

  /// As the school's own page sends it.
  Map<String, String> toFields({required String userName}) => {
        'ZXBT': title,
        'ZXQID': zone.value,
        'ZXLXID': type.id,
        'WT': text,
        'HOW_TODO': type == ConsultingType.complaint ? wish : '',
        'TP': '',
        'GK': 'NO',
        'XXTX': wantsNotice ? '1' : '0',
        'LXFS': phone,
        'TWRXM': userName,
        'LY': '0',
      };
}
