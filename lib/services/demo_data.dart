import '../models/course_block_data.dart';
import '../models/course_category_catalog.dart';
import '../models/exam_entry.dart';
import '../models/schedule_result.dart';
import '../models/score_entry.dart';
import '../models/week_spec.dart';

/// Built-in offline demonstration dataset for immediate exploration without login.
class DemoData {
  const DemoData._();

  static ScheduleResult schedule({
    CourseCategoryCatalog? catalog,
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();
    // Choose a Monday 4 weeks before today so the user lands in week 5.
    final weekdayOffset = ref.weekday - DateTime.monday;
    final thisMonday = DateTime(ref.year, ref.month, ref.day)
        .subtract(Duration(days: weekdayOffset));
    final startDate = thisMonday.subtract(const Duration(days: 28));

    CourseBlockData make({
      required String id,
      required String name,
      required String code,
      required String teacher,
      required String room,
      required int weekday,
      required int start,
      required int end,
      required String weeks,
      required double credit,
      String? fallbackCategory,
    }) {
      return CourseBlockData(
        id: id,
        name: name,
        courseCode: code,
        teacher: teacher,
        classroom: room,
        weekday: weekday,
        startSection: start,
        endSection: end,
        weekSpec: WeekSpec.parse(weeks),
        credits: credit,
        category: catalog?.resolveCategory(courseCode: code) ?? fallbackCategory,
      );
    }

    return ScheduleResult(
      semester: '2025-2026-2',
      availableSemesters: const ['2025-2026-1', '2025-2026-2'],
      semesterStartDate: startDate,
      totalWeeks: 20,
      syncedAt: ref,
      source: 'demo',
      courses: [
        make(
          id: 'demo_1',
          name: '高等数学（下）',
          code: '10020102',
          teacher: '张明',
          room: '第四教学楼 A201',
          weekday: 1,
          start: 1,
          end: 2,
          weeks: '1-16(周)',
          credit: 5.0,
          fallbackCategory: '数理基础',
        ),
        make(
          id: 'demo_2',
          name: '大学物理（上）',
          code: '10030101',
          teacher: '李华',
          room: '第二教学楼 305',
          weekday: 1,
          start: 6,
          end: 7,
          weeks: '1-16(周)',
          credit: 3.5,
          fallbackCategory: '数理基础',
        ),
        make(
          id: 'demo_3',
          name: '数据结构与算法',
          code: '08090201',
          teacher: '陈晓',
          room: '电光学院 B104',
          weekday: 2,
          start: 3,
          end: 5,
          weeks: '1-14(周)',
          credit: 4.0,
          fallbackCategory: '专业课',
        ),
        make(
          id: 'demo_4',
          name: '物理实验（一）',
          code: '10030901',
          teacher: '王芳',
          room: '基础实验楼 402',
          weekday: 2,
          start: 8,
          end: 10,
          weeks: '3-15周(单)',
          credit: 1.5,
          fallbackCategory: '实验实践',
        ),
        make(
          id: 'demo_5',
          name: '大学英语（四）',
          code: '12010402',
          teacher: '周敏',
          room: '逸夫楼 208',
          weekday: 3,
          start: 1,
          end: 2,
          weeks: '1-16(周)',
          credit: 2.0,
          fallbackCategory: '外语',
        ),
        make(
          id: 'demo_6',
          name: '数字逻辑设计',
          code: '08090105',
          teacher: '刘伟',
          room: '第四教学楼 B306',
          weekday: 3,
          start: 6,
          end: 8,
          weeks: '2-16(双周)',
          credit: 3.0,
          fallbackCategory: '专业课',
        ),
        // Intentionally overlaps demo_6 in even weeks when viewing week 6/8,
        // and demonstrates multi-course slot handling.
        make(
          id: 'demo_7',
          name: '创新创业基础',
          code: '1630701',
          teacher: '赵雪',
          room: '艺文馆 102',
          weekday: 3,
          start: 6,
          end: 7,
          weeks: '1-12(周)',
          credit: 1.5,
          fallbackCategory: '通识素质',
        ),
        make(
          id: 'demo_8',
          name: '体育专项（羽毛球）',
          code: '04010012',
          teacher: '孙强',
          room: '体育馆主馆',
          weekday: 4,
          start: 8,
          end: 9,
          weeks: '1-16(周)',
          credit: 1.0,
          fallbackCategory: '体育',
        ),
        make(
          id: 'demo_9',
          name: '马克思主义基本原理',
          code: '03050002',
          teacher: '吴婷',
          room: '第一教学楼 101',
          weekday: 5,
          start: 3,
          end: 5,
          weeks: '1-16(周)',
          credit: 3.0,
          fallbackCategory: '思政',
        ),
        make(
          id: 'demo_10',
          name: '工程伦理与学术规范',
          code: '08000010',
          teacher: '韩林',
          room: '第四教学楼 C102',
          weekday: 5,
          start: 11,
          end: 12,
          weeks: '4-11(周)',
          credit: 1.0,
          fallbackCategory: '通识素质',
        ),
      ],
    );
  }

  static List<ScoreEntry> scores() => const [
        ScoreEntry(
          id: 'demo_s1',
          semester: '2025-2026-1',
          courseCode: '10020101',
          courseName: '高等数学（上）',
          scoreText: '92',
          credit: 5.0,
          gpa: 4.2,
          courseAttribute: '必修',
          courseNature: '数理基础',
        ),
        ScoreEntry(
          id: 'demo_s2',
          semester: '2025-2026-1',
          courseCode: '08090101',
          courseName: 'C++ 程序设计',
          scoreText: '95',
          credit: 3.5,
          gpa: 4.5,
          courseAttribute: '必修',
          courseNature: '专业课',
        ),
        ScoreEntry(
          id: 'demo_s3',
          semester: '2025-2026-1',
          courseCode: '12010401',
          courseName: '大学英语（三）',
          scoreText: '86',
          credit: 2.0,
          gpa: 3.6,
          courseAttribute: '必修',
          courseNature: '外语',
        ),
        ScoreEntry(
          id: 'demo_s4',
          semester: '2025-2026-1',
          courseCode: '03050001',
          courseName: '中国近现代史纲要',
          scoreText: '良',
          credit: 3.0,
          gpa: 3.5,
          courseAttribute: '必修',
          courseNature: '思政',
        ),
        ScoreEntry(
          id: 'demo_s5',
          semester: '2024-2025-2',
          courseCode: '10020201',
          courseName: '线性代数',
          scoreText: '89',
          credit: 3.0,
          gpa: 3.9,
          courseAttribute: '必修',
          courseNature: '数理基础',
        ),
        ScoreEntry(
          id: 'demo_s6',
          semester: '2024-2025-2',
          courseCode: '08090103',
          courseName: '离散数学',
          scoreText: '84',
          credit: 3.0,
          gpa: 3.4,
          courseAttribute: '必修',
          courseNature: '专业课',
        ),
        ScoreEntry(
          id: 'demo_s7',
          semester: '2024-2025-2',
          courseCode: '1630701',
          courseName: '科技文献检索',
          scoreText: '优',
          credit: 1.5,
          gpa: 4.5,
          courseAttribute: '选修',
          courseNature: '通识素质',
        ),
      ];

  static List<ExamEntry> exams({DateTime? now}) {
    final base = now ?? DateTime.now();
    DateTime dayOffset(int days, int hour, int minute) {
      final d = base.add(Duration(days: days));
      return DateTime(d.year, d.month, d.day, hour, minute);
    }

    return [
      ExamEntry(
        id: 'demo_e1',
        courseName: '高等数学（下）',
        courseCode: '10020102',
        startDateTime: dayOffset(6, 9, 0),
        endDateTime: dayOffset(6, 11, 0),
        room: '第四教学楼 A201',
        seat: '18',
        campus: '南京校区',
        examType: '期中测试',
      ),
      ExamEntry(
        id: 'demo_e2',
        courseName: '大学物理（上）',
        courseCode: '10030101',
        startDateTime: dayOffset(14, 14, 0),
        endDateTime: dayOffset(14, 16, 0),
        room: '第二教学楼 305',
        seat: '09',
        campus: '南京校区',
        examType: '期末考试',
      ),
      ExamEntry(
        id: 'demo_e3',
        courseName: '数据结构与算法',
        courseCode: '08090201',
        startDateTime: dayOffset(21, 9, 0),
        endDateTime: dayOffset(21, 11, 0),
        room: '电光学院机房 302',
        seat: '27',
        campus: '南京校区',
        examType: '期末考试',
      ),
    ];
  }
}
