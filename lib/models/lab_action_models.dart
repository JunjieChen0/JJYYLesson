import 'site_option.dart';

/// A file on one of the school's lab pages.
class LabFile {
  const LabFile({required this.name, required this.uri});

  final String name;
  final Uri uri;

  bool get isPdf => name.toLowerCase().endsWith('.pdf');
}

/// The page to prepare a lab or to hand in its report.
class LabReport {
  const LabReport({
    required this.uri,
    this.requirement = '',
    this.body = '',
    this.state = '',
    this.score = '',
    this.totalScore = '',
    this.teacherFiles = const [],
    this.reports = const [],
    this.otherFiles = const [],
    this.isEmpty = false,
  });

  final Uri uri;

  /// What the teacher asks for, as HTML.
  final String requirement;

  /// What the student wrote on the page itself, as HTML.
  final String body;

  /// In the school's words.
  final String state;
  final String score;
  final String totalScore;

  final List<LabFile> teacherFiles;

  /// What was handed in.
  final List<LabFile> reports;
  final List<LabFile> otherFiles;

  /// The school answers with nothing until the lab has been arranged.
  final bool isEmpty;
}

/// Messages about one lab. Each is a list of columns with their headings.
class LabMessages {
  const LabMessages({required this.uri, required this.items});

  final Uri uri;
  final List<List<({String label, String value})>> items;
}

/// One thing to rate with stars.
class LabRatingItem {
  const LabRatingItem({
    required this.field,
    required this.label,
    required this.values,
    this.stars = 0,
  });

  final String field;
  final String label;

  /// What to send for one star, two stars and so on.
  final List<String> values;

  /// What has been chosen; 0 for nothing.
  final int stars;
}

/// A text the student may write.
class LabRatingText {
  const LabRatingText({
    required this.field,
    required this.label,
    this.text = '',
  });

  final String field;
  final String label;
  final String text;
}

/// The form to rate a lab with.
class LabRating {
  const LabRating({
    required this.uri,
    required this.form,
    required this.items,
    required this.texts,
    required this.groupSizeField,
    required this.groupSize,
    required this.bookField,
    required this.bookOptions,
    required this.book,
    required this.canSubmit,
    this.alerts = const [],
  });

  final Uri uri;

  /// All fields as the page has them, with the button to submit.
  final Map<String, String> form;
  final List<LabRatingItem> items;
  final List<LabRatingText> texts;
  final String groupSizeField;
  final String groupSize;

  /// Whether there is a textbook.
  final String bookField;
  final List<SiteOption> bookOptions;
  final String? book;
  final bool canSubmit;

  /// Message boxes the page has in any case, for example for empty fields.
  final List<String> alerts;

  /// What is filled in, by field.
  Map<String, String> get choices => {
        for (final item in items)
          item.field: item.stars == 0 ? '' : item.values[item.stars - 1],
        for (final text in texts) text.field: text.text,
        groupSizeField: groupSize,
        bookField: book ?? '',
      };
}
