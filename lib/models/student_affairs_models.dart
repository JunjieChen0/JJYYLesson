/// One function of the student affairs system, such as asking for leave.
class XgFunction {
  const XgFunction({required this.name, required this.url});

  factory XgFunction.fromJson(Map<String, dynamic> json) => XgFunction(
        name: xgText(json['serviceName']),
        url: xgText(json['serviceUrlMobile']),
      );

  Map<String, dynamic> toJson() => {
        'serviceName': name,
        'serviceUrlMobile': url,
      };

  final String name;

  /// A path on the school's mobile site, or a full address elsewhere.
  final String url;
}

class XgFunctionGroup {
  const XgFunctionGroup({required this.name, required this.functions});

  factory XgFunctionGroup.fromJson(Map<String, dynamic> json) =>
      XgFunctionGroup(
        name: xgText(json['tagName']),
        functions: [
          for (final item in xgMaps(json['children']))
            if (XgFunction.fromJson(item) case final function
                when function.name.isNotEmpty && function.url.isNotEmpty)
              function,
        ],
      );

  final String name;
  final List<XgFunction> functions;
}

class XgTodo {
  const XgTodo({required this.title, required this.count, required this.url});

  factory XgTodo.fromJson(Map<String, dynamic> json) => XgTodo(
        title: xgText(json['title']),
        count: xgInt(json['count']),
        url: xgText(json['redirectUrlMobile']),
      );

  final String title;
  final int count;
  final String url;
}

class XgNotice {
  const XgNotice({
    required this.id,
    required this.title,
    required this.publisher,
    required this.publishedAt,
    required this.isRead,
    required this.isUrgent,
  });

  factory XgNotice.fromJson(Map<String, dynamic> json) {
    final unit = xgText(json['publishedUnit']);
    return XgNotice(
      id: xgText(json['uuid']),
      title: xgText(json['noticeTitle']),
      publisher: unit.isEmpty ? xgText(json['publishedBy']) : unit,
      publishedAt: xgText(json['publishedTime']),
      isRead: xgInt(json['isRead']) == 1,
      isUrgent: xgInt(json['isUrgency']) == 1,
    );
  }

  final String id;
  final String title;
  final String publisher;
  final String publishedAt;
  final bool isRead;
  final bool isUrgent;
}

class XgNoticePage {
  const XgNoticePage({required this.notices, required this.total});

  final List<XgNotice> notices;
  final int total;
}

class XgAttachment {
  const XgAttachment({required this.id, required this.fileName});

  factory XgAttachment.fromJson(Map<String, dynamic> json) => XgAttachment(
        id: xgText(json['uuid']),
        fileName: '${xgText(json['title'])}${xgText(json['fileExtension'])}',
      );

  final String id;
  final String fileName;
}

class XgNoticeDetail {
  const XgNoticeDetail({
    required this.notice,
    required this.html,
    required this.attachments,
    required this.needsUpload,
    required this.meetingTime,
    required this.meetingPlace,
  });

  factory XgNoticeDetail.fromJson(Map<String, dynamic> json) {
    final type = xgInt(json['noticeType']);
    final receiver = json['receiver'];
    final begin = xgText(json['meetingBeginTime']);
    final end = xgText(json['meetingEndTime']);
    return XgNoticeDetail(
      notice: XgNotice.fromJson(json),
      html: xgText(json['noticeContent']),
      attachments: [
        for (final item in xgMaps(json['attachments']))
          XgAttachment.fromJson(item),
      ],
      needsUpload: type == 2 &&
          !(receiver is Map && xgInt(receiver['isUpload']) == 1),
      meetingTime: type == 3 && begin.isNotEmpty ? '$begin – $end' : '',
      meetingPlace: type == 3 ? xgText(json['meetingAddress']) : '',
    );
  }

  final XgNotice notice;
  final String html;
  final List<XgAttachment> attachments;

  /// The notice asks for material that has not been handed in yet.
  final bool needsUpload;
  final String meetingTime;
  final String meetingPlace;
}

/// Everything on the first page. Parts that failed to load are null.
class XgHome {
  const XgHome({
    required this.groups,
    required this.favorites,
    required this.todos,
    required this.notices,
  });

  final List<XgFunctionGroup> groups;
  final List<XgFunction> favorites;
  final List<XgTodo>? todos;
  final List<XgNotice>? notices;
}

String xgText(Object? value) => value == null ? '' : '$value'.trim();

int xgInt(Object? value) => switch (value) {
      final num number => number.toInt(),
      final bool flag => flag ? 1 : 0,
      _ => int.tryParse(xgText(value)) ?? 0,
    };

List<Map<String, dynamic>> xgMaps(Object? value) =>
    value is List ? value.whereType<Map<String, dynamic>>().toList() : const [];
