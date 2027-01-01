import '../data/schedule_time_format.dart';
import '../models/agenda_models.dart';
import '../models/cet_score_entry.dart';
import '../models/course_block_data.dart';
import '../models/course_note.dart';
import '../models/degree_plan.dart';
import '../models/exam_entry.dart';
import '../models/library_models.dart';
import '../models/schedule_result.dart';
import '../models/score_entry.dart';
import '../models/week_spec.dart';

/// Provides an isolated, zero-login NJUST CS sample dataset for instant app preview,
/// App Store screenshots, and end-to-end UX verification.
class DemoModeService {
  DemoModeService._();

  static ScheduleResult buildDemoSchedule({DateTime? now}) {
    final clock = now ?? ScheduleTimeFormat.nowBeijing();
    final start = ScheduleResult.snapToMonday(
      clock.subtract(const Duration(days: 35)),
    );
    return ScheduleResult(
      semester: '2025-2026-2 (演示)',
      availableSemesters: const ['2025-2026-2 (演示)'],
      semesterStartDate: start,
      totalWeeks: 20,
      source: 'demo_mode',
      syncedAt: clock,
      courses: [
        CourseBlockData(
          id: 'demo_1',
          name: '操作系统',
          courseCode: '0610101',
          teacher: '张明远',
          classroom: '四工A203',
          weekday: 1,
          startSection: 1,
          endSection: 2,
          weekSpec: WeekSpec.parse('1-16周'),
          credits: 4.0,
          category: '专业课',
        ),
        CourseBlockData(
          id: 'demo_2',
          name: '计算机网络',
          courseCode: '0610203',
          teacher: '陈思远',
          classroom: '二工302',
          weekday: 1,
          startSection: 6,
          endSection: 7,
          weekSpec: WeekSpec.parse('1-16周'),
          credits: 3.5,
          category: '专业课',
        ),
        CourseBlockData(
          id: 'demo_3',
          name: '概率论与数理统计',
          courseCode: '0910018',
          teacher: '周立',
          classroom: '一工204',
          weekday: 2,
          startSection: 3,
          endSection: 4,
          weekSpec: WeekSpec.parse('1-14周'),
          credits: 3.0,
          category: '数理基础',
        ),
        CourseBlockData(
          id: 'demo_4',
          name: '大学物理实验(二)',
          courseCode: '0910305',
          teacher: '实验中心',
          classroom: '物理实验楼301',
          weekday: 2,
          startSection: 8,
          endSection: 10,
          weekSpec: WeekSpec.parse('2-12双周'),
          credits: 1.5,
          category: '实验实践',
        ),
        CourseBlockData(
          id: 'demo_5',
          name: '编译原理',
          courseCode: '0610402',
          teacher: '林致远',
          classroom: '四工B105',
          weekday: 3,
          startSection: 1,
          endSection: 2,
          weekSpec: WeekSpec.parse('1-16周'),
          credits: 3.5,
          category: '专业课',
        ),
        CourseBlockData(
          id: 'demo_6',
          name: '学术英语写作与交流',
          courseCode: '1210109',
          teacher: 'Emily Wang',
          classroom: '外语楼402',
          weekday: 4,
          startSection: 4,
          endSection: 5,
          weekSpec: WeekSpec.parse('1-16周'),
          credits: 2.0,
          category: '外语',
        ),
        CourseBlockData(
          id: 'demo_7',
          name: '体育专项 · 羽毛球',
          courseCode: '1510012',
          teacher: '刘教练',
          classroom: '体育馆二楼',
          weekday: 4,
          startSection: 8,
          endSection: 9,
          weekSpec: WeekSpec.parse('1-16周'),
          credits: 1.0,
          category: '体育',
        ),
        CourseBlockData(
          id: 'demo_8',
          name: '人工智能伦理与前沿',
          courseCode: '1810025',
          teacher: '赵教授',
          classroom: '艺文馆201',
          weekday: 5,
          startSection: 11,
          endSection: 12,
          weekSpec: WeekSpec.parse('3-12周'),
          credits: 2.0,
          category: '通识素质',
        ),
      ],
    );
  }

  static List<ScoreEntry> buildDemoScores() => const [
        ScoreEntry(
          id: 'ds_1',
          semester: '2024-2025-1',
          courseCode: '0910001',
          courseName: '高等数学A(上)',
          scoreText: '91',
          credit: 5.5,
          gpa: 4.1,
          courseAttribute: '必修',
        ),
        ScoreEntry(
          id: 'ds_2',
          semester: '2024-2025-1',
          courseCode: '0610002',
          courseName: 'C++程序设计基础',
          scoreText: '94',
          credit: 4.0,
          gpa: 4.4,
          courseAttribute: '必修',
        ),
        ScoreEntry(
          id: 'ds_3',
          semester: '2024-2025-1',
          courseCode: '1410001',
          courseName: '思想道德与法治',
          scoreText: '89',
          credit: 3.0,
          gpa: 3.9,
          courseAttribute: '必修',
        ),
        ScoreEntry(
          id: 'ds_4',
          semester: '2024-2025-2',
          courseCode: '0910002',
          courseName: '高等数学A(下)',
          scoreText: '88',
          credit: 5.5,
          gpa: 3.8,
          courseAttribute: '必修',
        ),
        ScoreEntry(
          id: 'ds_5',
          semester: '2024-2025-2',
          courseCode: '0910010',
          courseName: '线性代数',
          scoreText: '92',
          credit: 3.0,
          gpa: 4.2,
          courseAttribute: '必修',
        ),
        ScoreEntry(
          id: 'ds_6',
          semester: '2024-2025-2',
          courseCode: '1210002',
          courseName: '大学英语(二)',
          scoreText: '87',
          credit: 3.5,
          gpa: 3.7,
          courseAttribute: '必修',
        ),
        ScoreEntry(
          id: 'ds_7',
          semester: '2024-2025-2',
          courseCode: '0610015',
          courseName: '数据结构与算法',
          scoreText: '95',
          credit: 4.5,
          gpa: 4.5,
          courseAttribute: '必修',
        ),
        ScoreEntry(
          id: 'ds_8',
          semester: '2025-2026-1',
          courseCode: '0610088',
          courseName: '计算机组成原理',
          scoreText: '90',
          credit: 4.0,
          gpa: 4.0,
          courseAttribute: '必修',
        ),
        ScoreEntry(
          id: 'ds_9',
          semester: '2025-2026-1',
          courseCode: '0610099',
          courseName: '计算机组成课程设计',
          scoreText: '优',
          credit: 2.0,
          gpa: 4.0,
          courseAttribute: '实践',
        ),
        ScoreEntry(
          id: 'ds_10',
          semester: '2025-2026-1',
          courseCode: '1510003',
          courseName: '大学体育(三)',
          scoreText: '良+',
          credit: 1.0,
          gpa: 3.3,
          courseAttribute: '必修',
        ),
        ScoreEntry(
          id: 'ds_11',
          semester: '2025-2026-1',
          courseCode: '1810008',
          courseName: '中国古代科技史导论',
          scoreText: '优',
          credit: 2.0,
          gpa: 4.0,
          courseAttribute: '任选',
          courseNature: '通识教育选修课',
        ),
      ];

  /// Goes with [buildDemoScores] and [buildDemoSchedule].
  static const DegreePlan demoPlan = DegreePlan(
    courses: [
      PlanCourse(
        term: '2024-2025-1',
        code: '0910001',
        name: '高等数学A(上)',
        credits: 5.5,
        attribute: '必修',
        nature: '通识教育课',
      ),
      PlanCourse(
        term: '2024-2025-1',
        code: '0610002',
        name: 'C++程序设计基础',
        credits: 4,
        attribute: '必修',
        nature: '专业教育课',
      ),
      PlanCourse(
        term: '2024-2025-1',
        code: '1410001',
        name: '思想道德与法治',
        credits: 3,
        attribute: '必修',
        nature: '通识教育课',
      ),
      PlanCourse(
        term: '2024-2025-2',
        code: '0910002',
        name: '高等数学A(下)',
        credits: 5.5,
        attribute: '必修',
        nature: '通识教育课',
      ),
      PlanCourse(
        term: '2024-2025-2',
        code: '0910010',
        name: '线性代数',
        credits: 3,
        attribute: '必修',
        nature: '通识教育课',
      ),
      PlanCourse(
        term: '2024-2025-2',
        code: '1210002',
        name: '大学英语(二)',
        credits: 3.5,
        attribute: '必修',
        nature: '通识教育课',
      ),
      PlanCourse(
        term: '2024-2025-2',
        code: '0610015',
        name: '数据结构与算法',
        credits: 4.5,
        attribute: '必修',
        nature: '专业教育课',
      ),
      PlanCourse(
        term: '2025-2026-1',
        code: '0610088',
        name: '计算机组成原理',
        credits: 4,
        attribute: '必修',
        nature: '专业教育课',
      ),
      PlanCourse(
        term: '2025-2026-1',
        code: '0610099',
        name: '计算机组成课程设计',
        credits: 2,
        attribute: '必修',
        nature: '专业教育课',
      ),
      PlanCourse(
        term: '2025-2026-1',
        code: '1510003',
        name: '大学体育(三)',
        credits: 1,
        attribute: '必修',
        nature: '通识教育课',
      ),
      PlanCourse(
        term: '2025-2026-2',
        code: '0610101',
        name: '操作系统',
        credits: 4,
        attribute: '必修',
        nature: '专业教育课',
      ),
      PlanCourse(
        term: '2025-2026-2',
        code: '0610203',
        name: '计算机网络',
        credits: 3.5,
        attribute: '必修',
        nature: '专业教育课',
      ),
      PlanCourse(
        term: '2025-2026-2',
        code: '0910018',
        name: '概率论与数理统计',
        credits: 3,
        attribute: '必修',
        nature: '学科教育课',
      ),
      PlanCourse(
        term: '2025-2026-2',
        code: '0910305',
        name: '大学物理实验(二)',
        credits: 1.5,
        attribute: '必修',
        nature: '学科教育课',
      ),
      PlanCourse(
        term: '2025-2026-2',
        code: '0610402',
        name: '编译原理',
        credits: 3.5,
        attribute: '必修',
        nature: '专业教育课',
      ),
      PlanCourse(
        term: '2025-2026-2',
        code: '1210109',
        name: '学术英语写作与交流',
        credits: 2,
        attribute: '限选',
        nature: '通识教育课',
      ),
      PlanCourse(
        term: '2026-2027-1',
        code: '0610501',
        name: '软件工程',
        credits: 2,
        attribute: '必修',
        nature: '专业教育课',
      ),
      PlanCourse(
        term: '2026-2027-1',
        code: '0610601',
        name: '云计算',
        credits: 2,
        attribute: '任选',
        nature: '交叉融合课',
      ),
      PlanCourse(
        term: '2026-2027-1',
        code: '0610602',
        name: '移动应用开发',
        credits: 2,
        attribute: '任选',
        nature: '专业选修课',
      ),
      PlanCourse(
        term: '2027-2028-2',
        code: '0610900',
        name: '毕业设计',
        credits: 10,
        attribute: '必修',
        nature: '专业教育课',
      ),
    ],
    degreeGpa: '3.92',
  );

  static const PlanGoals demoPlanGoals = PlanGoals(general: 10, major: 10);

  static List<CetScoreEntry> buildDemoCetScores() => const [
        CetScoreEntry(
          id: 'demo_cet4',
          examName: '全国大学英语四级考试 (CET-4)',
          scoreText: '596',
          totalScore: '596',
          writtenScore: '596',
          examDate: '2024-12-14',
        ),
        CetScoreEntry(
          id: 'demo_cet6',
          examName: '全国大学英语六级考试 (CET-6)',
          scoreText: '548',
          totalScore: '548',
          writtenScore: '548',
          examDate: '2025-06-14',
        ),
      ];

  static List<ExamEntry> buildDemoExams({DateTime? now}) {
    final clock = now ?? ScheduleTimeFormat.nowBeijing();
    final d1 = DateTime(clock.year, clock.month, clock.day + 5, 9, 0);
    final d2 = DateTime(clock.year, clock.month, clock.day + 11, 14, 0);
    return [
      ExamEntry(
        id: 'demo_ex1',
        courseName: '操作系统',
        courseCode: '0610101',
        startDateTime: d1,
        endDateTime: d1.add(const Duration(minutes: 110)),
        room: '四工B302',
        seat: '18',
        campus: '孝陵卫校区',
        examType: '期末考试',
      ),
      ExamEntry(
        id: 'demo_ex2',
        courseName: '计算机网络',
        courseCode: '0610203',
        startDateTime: d2,
        endDateTime: d2.add(const Duration(minutes: 110)),
        room: '二工106',
        seat: '07',
        campus: '孝陵卫校区',
        examType: '期末考试',
      ),
    ];
  }

  static List<AgendaTask> buildDemoTasks() {
    final today = ScheduleTimeFormat.todayBeijing();
    DateTime at(int days, int hour) =>
        DateTime(today.year, today.month, today.day + days, hour);
    return [
      AgendaTask(
        id: 'demo_a1',
        title: '科创项目组会',
        due: at(1, 19),
        hasTime: true,
        repeat: AgendaRepeat.weekly,
      ),
      AgendaTask(id: 'demo_a2', title: '还图书馆的书', due: at(2, 0)),
    ];
  }

  static Map<String, CourseNoteData> buildDemoNotes() {
    final due = DateTime.now().add(const Duration(days: 3));
    return {
      '操作系统': CourseNoteData(
        courseKey: '操作系统',
        noteText: '实验四：进程调度模拟器代码周五前提交至学习通',
        teacherContact: 'QQ群 782410955',
        todos: [
          CourseTodoItem(
            id: 'demo_t1',
            title: '提交 OS 实验四实验报告',
            dueDate: due,
          ),
        ],
      ),
    };
  }

  static List<LibraryLoanRecord> buildDemoLoans({DateTime? now}) {
    final clock = now ?? DateTime.now();
    return [
      LibraryLoanRecord(
        id: 'demo_lib_1',
        title: '深入理解计算机系统（原书第3版）',
        barcode: 'DEMO9001',
        dueDate: DateTime(clock.year, clock.month, clock.day + 3),
        location: '三楼中文书库 TP301',
        isManual: false,
      ),
      LibraryLoanRecord(
        id: 'demo_lib_2',
        title: 'Operating Systems: Three Easy Pieces',
        barcode: 'DEMO9002',
        dueDate: DateTime(clock.year, clock.month, clock.day + 14),
        location: '二楼外文阅览室',
        isManual: false,
      ),
    ];
  }
}
