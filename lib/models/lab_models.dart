import 'site_option.dart';

/// The buttons that have a page of their own in the app.
enum LabActionKind {
  preview('lbyx'),
  report('lbbg'),
  messages('btnhd'),
  rating('btnpj');

  const LabActionKind(this.control);

  /// What the school's page calls the button, after the row it is in.
  final String control;
}

/// A button on the school's page that opens another page.
class LabAction {
  const LabAction({required this.label, required this.fields});

  /// In the school's words.
  final String label;

  /// What pressing it adds to the form of the page.
  final Map<String, String> fields;

  LabActionKind? get kind {
    final controls = {
      for (final name in fields.entries.expand((e) => [e.key, e.value]))
        name.split(r'$').last,
    };
    return LabActionKind.values
        .where((kind) => controls.contains(kind.control))
        .firstOrNull;
  }
}

/// One lab session of a course.
class LabTask {
  const LabTask({
    required this.name,
    this.hours = '',
    this.teacher = '',
    this.time = '',
    this.place = '',
    this.state = '',
    this.previewDue = '',
    this.reportDue = '',
    this.actions = const [],
  });

  static const String doneState = '完成';

  final String name;
  final String hours;
  final String teacher;
  final String time;
  final String place;

  /// In the school's words.
  final String state;
  final String previewDue;
  final String reportDue;

  /// What can be done on the school's pages.
  final List<LabAction> actions;

  bool get isDone => state == doneState;
}

class LabGrade {
  const LabGrade({
    required this.name,
    this.kind = '',
    this.hours = '',
    this.teacher = '',
    this.score = '',
  });

  final String name;
  final String kind;
  final String hours;
  final String teacher;

  /// A number, or why there is none.
  final String score;

  bool get hasScore => double.tryParse(score) != null;
}

/// The course name out of “[未完成][04026806]模拟电子线路:2.5学分8学时”.
String labCourseName(String label) {
  final name = label
      .replaceFirst(RegExp(r'^(\[[^\]]*\])+'), '')
      .replaceFirst(RegExp(r'[:：][\d.]+学分.*$'), '');
  return name.isEmpty ? label : name;
}

/// The rows of one course in one term, with what else can be chosen.
class LabTable<T> {
  const LabTable({
    required this.terms,
    required this.term,
    required this.courses,
    required this.course,
    required this.rows,
    this.form = const {},
  });

  final List<SiteOption> terms;
  final String term;
  final List<SiteOption> courses;
  final String course;
  final List<T> rows;

  /// The fields that ask the site for this table, or another one, again.
  final Map<String, String> form;
}

/// A room that can be booked for open experiments.
class LabRoom {
  const LabRoom({
    required this.name,
    this.lab = '',
    this.devices = '',
    this.until = '',
    this.state = '',
    this.isOpen = false,
  });

  final String name;
  final String lab;
  final String devices;
  final String until;

  /// Why it cannot be booked, in the school's words.
  final String state;
  final bool isOpen;
}
