import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/models/cet_score_entry.dart';
import 'package:njust_schedule/models/course_category_catalog.dart';
import 'package:njust_schedule/models/exam_entry.dart';
import 'package:njust_schedule/models/schedule_result.dart';
import 'package:njust_schedule/models/score_entry.dart';
import 'package:njust_schedule/repositories/exams_repository.dart';
import 'package:njust_schedule/repositories/schedule_repository.dart';
import 'package:njust_schedule/repositories/scores_repository.dart';
import 'package:njust_schedule/repositories/settings_repository.dart';
import 'package:njust_schedule/services/njust_jwc_service.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/viewmodels/exams_view_model.dart';
import 'package:njust_schedule/viewmodels/login_view_model.dart';
import 'package:njust_schedule/viewmodels/schedule_view_model.dart';
import 'package:njust_schedule/viewmodels/scores_view_model.dart';
import 'package:njust_schedule/viewmodels/settings_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _oldScore = ScoreEntry(
  id: 's1',
  semester: '2025-2026-1',
  courseName: '高等数学',
  scoreText: '90',
  credit: 5,
);
const _newScore = ScoreEntry(
  id: 's2',
  semester: '2025-2026-1',
  courseName: '大学物理',
  scoreText: '88',
  credit: 4,
);
final _newExam = ExamEntry(
  id: 'e1',
  courseName: '线性代数',
  // Far future: past exams are pruned against the real clock.
  startDateTime: DateTime(2099, 12, 20, 9),
  endDateTime: DateTime(2099, 12, 20, 11),
  room: '四工 101',
);

class _Calls {
  int schedule = 0;
  int scores = 0;
  int exams = 0;
  bool expired = false;
  bool emptyExams = false;
}

class _FakeJwc extends NjustJwcService {
  _FakeJwc(super.session, this.calls);

  final _Calls calls;

  void _check() {
    if (calls.expired) throw const IdsLoginException('会话已过期');
  }

  @override
  Future<ScheduleResult> fetchSchedule({
    String? semester,
    CourseCategoryCatalog? catalog,
  }) async {
    calls.schedule++;
    return const ScheduleResult(semester: '', courses: []);
  }

  @override
  Future<List<ScoreEntry>> fetchScores({String? semester}) async {
    calls.scores++;
    _check();
    return const [_oldScore, _newScore];
  }

  @override
  Future<List<CetScoreEntry>> fetchCetScores() async => const [];

  @override
  Future<List<ExamEntry>> fetchExams({String? semester}) async {
    calls.exams++;
    _check();
    return calls.emptyExams ? const [] : [_newExam];
  }

  @override
  Future<DateTime?> fetchSemesterStartDateFromJxzl({String? semester}) async =>
      null;
}

Future<(LoginViewModel, _Calls, ExamsViewModel)> _create({
  bool authenticated = true,
}) async {
  await ScoresRepository().saveScores(const [_oldScore]);
  final settingsVm = SettingsViewModel(repository: SettingsRepository());
  await settingsVm.initialize();
  final scheduleVm = ScheduleViewModel(
    repository: ScheduleRepository(),
    catalog: CourseCategoryCatalog.empty,
  );
  await scheduleVm.initialize();
  final scoresVm = ScoresViewModel(repository: ScoresRepository());
  await scoresVm.initialize();
  final examsVm = ExamsViewModel(repository: ExamsRepository());
  await examsVm.initialize();
  final calls = _Calls();
  final login = LoginViewModel(
    session: NjustSession(),
    settingsRepository: SettingsRepository(),
    scheduleViewModel: scheduleVm,
    scoresViewModel: scoresVm,
    examsViewModel: examsVm,
    settingsViewModel: settingsVm,
    jwcFactory: (s) => _FakeJwc(s, calls),
  );
  await login.initialize();
  login.setAuthenticatedForTest(authenticated);
  return (login, calls, examsVm);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    const sysChannel = MethodChannel('com.junjie.jjyylesson/system_integration');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(sysChannel, (call) async => null);
  });

  test('auto refresh fetches only scores and exams and reports new ones',
      () async {
    final (login, calls, _) = await _create();

    final diff = await login.autoRefreshScoresAndExams(
      now: DateTime(2026, 12, 4, 8),
    );

    expect(calls.schedule, 0);
    expect(diff, isNotNull);
    expect(diff!.newScores.map((e) => e.courseName), ['大学物理']);
    expect(diff.newExams.map((e) => e.courseName), ['线性代数']);
    expect(login.unacknowledgedDiff?.id, diff.id);
  });

  test('auto refresh is throttled to once per 30 minutes', () async {
    final (login, calls, _) = await _create();
    final t0 = DateTime(2026, 12, 4, 8);

    await login.autoRefreshScoresAndExams(now: t0);
    final second = await login.autoRefreshScoresAndExams(
      now: t0.add(const Duration(minutes: 29)),
    );
    expect(second, isNull);
    expect(calls.scores, 1);

    await login.autoRefreshScoresAndExams(
      now: t0.add(const Duration(minutes: 31)),
    );
    expect(calls.scores, 2);
  });

  test('auto refresh does nothing when not logged in', () async {
    final (login, calls, _) = await _create(authenticated: false);

    final diff = await login.autoRefreshScoresAndExams(
      now: DateTime(2026, 12, 4, 8),
    );

    expect(diff, isNull);
    expect(calls.scores, 0);
  });

  test('expired session fails silently without surfacing an error', () async {
    final (login, calls, _) = await _create();
    calls.expired = true;

    final diff = await login.autoRefreshScoresAndExams(
      now: DateTime(2026, 12, 4, 8),
    );

    expect(diff, isNull);
    expect(login.errorMessage, isNull);
    expect(login.needsCaptcha, isFalse);
    expect(login.isBusy, isFalse);
  });

  test('empty exam response does not wipe existing exams', () async {
    final (login, calls, examsVm) = await _create();
    await examsVm.setSyncedExams([_newExam]);
    calls.emptyExams = true;

    await login.autoRefreshScoresAndExams(now: DateTime(2026, 12, 4, 8));

    expect(calls.exams, 1);
    expect(examsVm.allExams.map((e) => e.courseName), ['线性代数']);
  });
}
