import 'site_option.dart';

/// A period in which something can be submitted.
class InnovationDeadline {
  const InnovationDeadline({
    required this.title,
    this.batch = '',
    this.start = '',
    this.end = '',
  });

  final String title;
  final String batch;
  final String start;
  final String end;
}

/// The steps of a project, in order.
enum InnovationStep {
  proposal('Item'),
  contract('JiHuaShu'),
  reports('JiDuBaoGao'),
  midterm('ZhongQi'),
  conclusion('JieTi');

  const InnovationStep(this.area);

  /// The part of the site it is on.
  final String area;
}

/// How the site colours a state.
enum InnovationTone { good, pending, bad, neutral }

class InnovationStage {
  const InnovationStage({
    this.state = '',
    this.tone = InnovationTone.neutral,
    this.reportsDone,
    this.reportsTotal,
    this.score = '',
    this.actionUri,
    this.pdfUri,
  });

  /// In the school's words; empty for reports, which are counted.
  final String state;
  final InnovationTone tone;
  final int? reportsDone;
  final int? reportsTotal;
  final String score;

  /// Where something can be filled in now.
  final Uri? actionUri;
  final Uri? pdfUri;
}

class InnovationProject {
  const InnovationProject({
    required this.name,
    required this.batch,
    this.type = '',
    this.number = '',
    this.level = '',
    this.stages = const {},
  });

  final String name;
  final String batch;
  final String type;
  final String number;
  final String level;
  final Map<InnovationStep, InnovationStage> stages;
}

class InnovationOverview {
  const InnovationOverview({
    required this.deadlines,
    required this.projects,
    this.isPartial = false,
  });

  final List<InnovationDeadline> deadlines;
  final List<InnovationProject> projects;

  /// Whether some steps could not be loaded.
  final bool isPartial;
}

/// What the list of topics can be narrowed down by.
enum InnovationFilter {
  batch('BatchID'),
  type('ItemType'),
  level('ApplyItemLevel'),
  college('XueYuanCode');

  const InnovationFilter(this.field);

  final String field;
}

class InnovationTopic {
  const InnovationTopic({
    required this.id,
    required this.name,
    this.type = '',
    this.subject = '',
    this.level = '',
    this.applicant = '',
    this.college = '',
    this.state = '',
    this.tone = InnovationTone.neutral,
    this.result = '',
    this.chooseUri,
  });

  final String id;
  final String name;
  final String type;
  final String subject;
  final String level;
  final String applicant;
  final String college;
  final String state;
  final InnovationTone tone;
  final String result;

  /// Null when it cannot be chosen.
  final Uri? chooseUri;
}

/// The topics that match, and the choices the site offers.
class InnovationTopics {
  const InnovationTopics({
    required this.count,
    required this.options,
    required this.chosen,
  });

  final int count;

  /// An empty value means “any”.
  final Map<InnovationFilter, List<SiteOption>> options;
  final Map<InnovationFilter, String> chosen;
}

class InnovationFile {
  const InnovationFile({required this.name, required this.uri});

  final String name;
  final Uri uri;
}

class InnovationMaterial {
  const InnovationMaterial({
    required this.title,
    required this.date,
    this.files = const [],
  });

  final String title;
  final String date;
  final List<InnovationFile> files;
}
