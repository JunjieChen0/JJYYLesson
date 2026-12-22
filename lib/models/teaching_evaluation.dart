/// Progress of one evaluation sheet as reported by the JWC course list.
enum EvaluationStatus { pending, saved, submitted }

/// One evaluation sheet: a course/teacher pair within a category such as
/// `理论课评教`. A theory course usually has two (`评教` and `评课`).
class EvaluationTask {
  const EvaluationTask({
    required this.categoryName,
    required this.courseCode,
    required this.courseName,
    required this.teacher,
    required this.scoreText,
    required this.status,
    required this.listUri,
    required this.editUri,
    this.sharesRow = false,
  });

  final String categoryName;
  final String courseCode;
  final String courseName;
  final String teacher;

  /// `总评分` column, e.g. `96.4`; `0` before anything is saved.
  final String scoreText;
  final EvaluationStatus status;
  final Uri listUri;
  final Uri editUri;

  /// The list row holds other sheets too, so its "已评" is not specific.
  final bool sharesRow;

  static const List<String> identityParams = [
    'pj01id',
    'jx02id',
    'jx0404id',
    'jg0101id',
  ];

  /// Stable across reloads, unlike the URL (which also carries the score).
  String get id => idOf(editUri);

  static String idOf(Uri editUri) =>
      identityParams.map((p) => editUri.queryParameters[p] ?? '').join('|');
}

class EvaluationOverview {
  const EvaluationOverview({
    required this.tasks,
    this.startDate = '',
    this.endDate = '',
    this.incomplete = false,
  });

  final List<EvaluationTask> tasks;
  final String startDate;
  final String endDate;

  /// JWC reported more rows than could be read.
  final bool incomplete;

  List<EvaluationTask> get drafts =>
      tasks.where((t) => t.status == EvaluationStatus.saved).toList();

  List<EvaluationTask> get pending =>
      tasks.where((t) => t.status == EvaluationStatus.pending).toList();

  EvaluationOverview withTasks(
    List<EvaluationTask> tasks, {
    required bool incomplete,
  }) =>
      EvaluationOverview(
        tasks: tasks,
        startDate: startDate,
        endDate: endDate,
        incomplete: incomplete,
      );

  int get submittedCount =>
      tasks.where((t) => t.status == EvaluationStatus.submitted).length;
}

class EvaluationOption {
  const EvaluationOption({
    required this.value,
    required this.label,
    required this.score,
  });

  final String value;
  final String label;
  final double score;
}

class EvaluationQuestion {
  const EvaluationQuestion({
    required this.id,
    required this.title,
    required this.options,
    this.selected,
  });

  final String id;
  final String title;
  final List<EvaluationOption> options;

  /// Index into [options]; null while unanswered.
  final int? selected;

  EvaluationQuestion withSelected(int index) => EvaluationQuestion(
        id: id,
        title: title,
        options: options,
        selected: index,
      );
}

/// Why JWC would refuse the sheet (mirrors `saveData()` on the JWC page).
enum EvaluationProblem { unanswered, sameColumn }

/// A form control in document order. Radio controls belong to [questionId].
typedef EvaluationField = ({String name, String value, String? questionId});

class EvaluationForm {
  const EvaluationForm({required this.fields, required this.questions});

  final List<EvaluationField> fields;
  final List<EvaluationQuestion> questions;

  int get answeredCount => questions.where((q) => q.selected != null).length;

  double get totalScore => questions.fold(
        0,
        (sum, q) => sum + (q.selected == null ? 0 : q.options[q.selected!].score),
      );

  EvaluationProblem? get problem {
    if (answeredCount < questions.length) return EvaluationProblem.unanswered;
    final first = questions.first.selected;
    return questions.every((q) => q.selected == first)
        ? EvaluationProblem.sameColumn
        : null;
  }

  EvaluationForm select(String questionId, int index) => EvaluationForm(
        fields: fields,
        questions: [
          for (final q in questions)
            q.id == questionId ? q.withSelected(index) : q,
        ],
      );

  /// Answers every question with the option at [index]; questions with fewer
  /// options get their last one.
  EvaluationForm fillAll(int index) => EvaluationForm(
        fields: fields,
        questions: [
          for (final q in questions)
            q.withSelected(index.clamp(0, q.options.length - 1)),
        ],
      );

  /// Second option for the first question, first option for all others: the
  /// top answers JWC accepts, as it rejects one identical column.
  EvaluationForm fillDefault() => fillAll(0).select(questions.first.id, 1);

  bool hasSameAnswers(EvaluationForm other) {
    final mine = {for (final q in questions) q.id: q.selected};
    return other.questions.length == questions.length &&
        other.questions.every((q) => mine[q.id] == q.selected);
  }

  /// Encodes the form the way a browser would: document order, repeated
  /// `pj06xh` fields kept, only the chosen radio of each group.
  String encode({required bool submit}) {
    final chosen = {
      for (final q in questions)
        if (q.selected != null) q.id: q.options[q.selected!].value,
    };
    return [
      for (final f in fields)
        if (f.questionId == null || chosen[f.questionId] == f.value)
          '${Uri.encodeQueryComponent(f.name)}='
              '${Uri.encodeQueryComponent(f.name == 'issubmit' ? (submit ? '1' : '0') : f.value)}',
    ].join('&');
  }
}

enum EvaluationSendState {
  /// JWC now reports the sheet as saved / submitted.
  confirmed,

  /// JWC answered but the sheet did not change.
  rejected,

  /// The outcome could not be established; must not be sent again blindly.
  uncertain,
}

class EvaluationSendResult {
  const EvaluationSendResult(this.state, {this.message = ''})
      : isLocal = false;

  /// Nothing was sent: the app itself stopped, for the reason in [message].
  const EvaluationSendResult.notSent(this.message)
      : state = EvaluationSendState.rejected,
        isLocal = true;

  final EvaluationSendState state;

  /// Reason given by JWC, if any, or by the app when [isLocal].
  final String message;
  final bool isLocal;
}
