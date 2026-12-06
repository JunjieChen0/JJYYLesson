import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/models/cet_score_entry.dart';
import 'package:njust_schedule/models/course_block_data.dart';
import 'package:njust_schedule/models/course_category_catalog.dart';
import 'package:njust_schedule/models/course_note.dart';
import 'package:njust_schedule/models/exam_entry.dart';
import 'package:njust_schedule/models/schedule_result.dart';
import 'package:njust_schedule/models/score_entry.dart';
import 'package:njust_schedule/models/week_spec.dart';
import 'package:njust_schedule/repositories/course_notes_repository.dart';
import 'package:njust_schedule/repositories/exams_repository.dart';
import 'package:njust_schedule/repositories/schedule_repository.dart';
import 'package:njust_schedule/repositories/scores_repository.dart';
import 'package:njust_schedule/repositories/settings_repository.dart';
import 'package:njust_schedule/services/njust_jwc_service.dart';
import 'package:njust_schedule/services/njust_session.dart';
import 'package:njust_schedule/viewmodels/course_notes_view_model.dart';
import 'package:njust_schedule/viewmodels/exams_view_model.dart';
import 'package:njust_schedule/viewmodels/login_view_model.dart';
import 'package:njust_schedule/viewmodels/schedule_view_model.dart';
import 'package:njust_schedule/viewmodels/scores_view_model.dart';
import 'package:njust_schedule/viewmodels/settings_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoopLoginSession extends NjustSession {
  @override
  Future<void> login({
    required String username,
    required String password,
    String? captcha,
    bool forceIdsLogin = false,
    bool verifyCredentials = false,
  }) async {}
}

class _StubJwc extends NjustJwcService {
  _StubJwc(super.session);

  @override
  Future<ScheduleResult> fetchSchedule({
    String? semester,
    CourseCategoryCatalog? catalog,
  }) async =>
      ScheduleResult(
        semester: '2025-2026-2',
        courses: [_course('real_1', '软件工程')],
      );

  @override
  Future<List<ScoreEntry>> fetchScores({String? semester}) async => const [
        ScoreEntry(
          id: 'real_s1',
          semester: '2025-2026-2',
          courseName: '软件工程',
          scoreText: '92',
          credit: 3.0,
        ),
      ];

  @override
  Future<List<CetScoreEntry>> fetchCetScores() async => const [];

  @override
  Future<List<ExamEntry>> fetchExams({String? semester}) async => const [];

  @override
  Future<DateTime?> fetchSemesterStartDateFromJxzl({String? semester}) async =>
      null;
}

CourseBlockData _course(String id, String name, {bool isCustom = false}) =>
    CourseBlockData(
      id: id,
      name: name,
      weekday: 5,
      startSection: 8,
      endSection: 9,
      weekSpec: WeekSpec.parse('1-16周'),
      isCustom: isCustom,
    );

class _Harness {
  _Harness._(this.schedule, this.scores, this.exams, this.notes, this.login);

  final ScheduleViewModel schedule;
  final ScoresViewModel scores;
  final ExamsViewModel exams;
  final CourseNotesViewModel notes;
  final LoginViewModel login;

  static Future<_Harness> create() async {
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
    final notesVm = CourseNotesViewModel(repository: CourseNotesRepository());
    await notesVm.initialize();
    final loginVm = LoginViewModel(
      session: _NoopLoginSession(),
      settingsRepository: SettingsRepository(),
      scheduleViewModel: scheduleVm,
      scoresViewModel: scoresVm,
      examsViewModel: examsVm,
      settingsViewModel: settingsVm,
      courseNotesViewModel: notesVm,
      jwcFactory: _StubJwc.new,
    );
    await loginVm.initialize();
    return _Harness._(scheduleVm, scoresVm, examsVm, notesVm, loginVm);
  }
}

Future<void> _seedRealData() async {
  await ScheduleRepository()
      .saveCustomCourses([_course('custom_1', '个人科研讨论', isCustom: true)]);
  await CourseNotesRepository().saveNotes({
    '操作系统': const CourseNoteData(courseKey: '操作系统', noteText: '周四带实验报告'),
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    const sysChannel = MethodChannel('com.junjie.jjyylesson/system_integration');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(sysChannel, (call) async => null);
  });

  test('logging in a real account from demo mode persists real data', () async {
    await _seedRealData();
    final h = await _Harness.create();
    await h.login.enterDemoMode();
    expect(h.login.isDemoMode, isTrue);

    final ok = await h.login.loginAndSyncAll(
      studentId: '923106840001',
      password: 'test-password',
    );

    expect(ok, isTrue);
    expect(h.login.isDemoMode, isFalse);
    // Synced data reached disk.
    final diskSchedule = await ScheduleRepository().loadSchedule();
    expect(diskSchedule?.courses.map((c) => c.name).toList(), ['软件工程']);
    expect(
      (await ScoresRepository().loadScores()).map((s) => s.id).toList(),
      ['real_s1'],
    );
    // Real custom courses / notes were restored, not replaced by demo state.
    expect(h.schedule.customCourses.map((c) => c.name).toList(), ['个人科研讨论']);
    expect(h.notes.noteFor('操作系统').noteText, '周四带实验报告');
    // Later edits persist normally.
    await h.schedule.addCustomCourse(_course('custom_2', '新增自定义课', isCustom: true));
    expect((await ScheduleRepository().loadCustomCourses()).length, 2);
  });

  test('leaving demo with clearCachedData keeps real disk data and resumes saving', () async {
    await _seedRealData();
    final h = await _Harness.create();
    await h.login.enterDemoMode();

    await h.login.logout(clearCachedData: true);

    expect(h.login.isDemoMode, isFalse);
    final diskCustom = await ScheduleRepository().loadCustomCourses();
    expect(diskCustom.map((c) => c.name).toList(), ['个人科研讨论']);
    expect(h.schedule.customCourses.map((c) => c.name).toList(), ['个人科研讨论']);
    expect(
      (await CourseNotesRepository().loadNotes())['操作系统']?.noteText,
      '周四带实验报告',
    );
    await h.notes.addTodo('操作系统', '交实验报告');
    expect(
      (await CourseNotesRepository().loadNotes())['操作系统']?.todos.length,
      1,
    );
  });
}
