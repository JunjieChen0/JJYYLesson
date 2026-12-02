import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/models/score_entry.dart';

void main() {
  test('GpaCalculator computes 4.00 full-scale GPA, weighted average, and exclusions', () {
    final entries = [
      const ScoreEntry(
        id: '1',
        semester: '2025-2026-1',
        courseName: '高数',
        scoreText: '95',
        credit: 4.0,
      ),
      const ScoreEntry(
        id: '2',
        semester: '2025-2026-1',
        courseName: '英语',
        scoreText: '80',
        credit: 2.0,
      ),
      const ScoreEntry(
        id: '3',
        semester: '2025-2026-1',
        courseName: '体育',
        scoreText: '60',
        credit: 1.0,
        included: false,
      ),
    ];

    final summary = GpaCalculator.compute(entries);
    expect(summary.courseCount, 2);
    expect(summary.passedCount, 2);
    expect(summary.failedCount, 0);
    expect(summary.totalCredits, 6.0);
    expect(summary.passedCredits, 6.0);
    // (95*4 + 80*2) / 6 = 540 / 6 = 90.0
    expect(summary.weightedAverage, closeTo(90.0, 0.01));
    // 95 maps to 4.00, 80 maps to 3.00 => (4.0*4 + 3.0*2) / 6 = 3.67
    expect(summary.gpa4Scale, closeTo(3.67, 0.01));
    expect(entries[0].effectiveGpa, 4.0);
    expect(entries[1].effectiveGpa, 3.0);
  });

  test('GpaCalculator maps all 10 NJUST levels, fullwidth symbols, and honors official gpa <= 4.00', () {
    const cases = <(String grade, double expectedGpa, double tenLevelScore)>[
      ('优', 4.0, 90),
      ('优秀', 4.0, 90),
      ('A', 4.0, 90),
      ('优-', 3.7, 87),
      ('优－', 3.7, 87),
      ('a-', 3.7, 87),
      ('良+', 3.3, 83),
      ('良＋', 3.3, 83),
      ('B+', 3.3, 83),
      ('良', 3.0, 80),
      ('良好', 3.0, 80),
      ('B', 3.0, 80),
      ('良-', 2.7, 76),
      ('B-', 2.7, 76),
      ('中+', 2.3, 73),
      ('C+', 2.3, 73),
      ('中', 2.0, 70),
      ('中等', 2.0, 70),
      ('C', 2.0, 70),
      ('中-', 1.5, 66),
      ('中－', 1.5, 66),
      ('C-', 1.5, 66),
      ('及格', 1.0, 60),
      ('D', 1.0, 60),
      ('不及格', 0.0, 0),
      ('F', 0.0, 0),
    ];

    for (final (grade, expectedGpa, tenLevelScore) in cases) {
      expect(
        GpaCalculator.gpa4FromScoreText(grade),
        expectedGpa,
        reason: 'GPA mismatch for $grade',
      );
      expect(
        GpaCalculator.parseNumericScore(
          grade,
          standard: LevelScoreStandard.njustTenLevel,
        ),
        tenLevelScore,
        reason: '10-level score mismatch for $grade',
      );
    }

    const official = ScoreEntry(
      id: 'c',
      semester: '2025-2026-1',
      courseName: '大物',
      scoreText: '88',
      credit: 3.0,
      gpa: 3.85,
    );
    expect(official.effectiveGpa, 3.85);
  });

  test('GpaCalculator supports switching between 10-level and 5-level midpoint weighted average standards', () {
    final entries = [
      const ScoreEntry(
        id: '1',
        semester: '2025-2026-1',
        courseName: '金工实习',
        scoreText: '优',
        credit: 2.0,
      ),
      const ScoreEntry(
        id: '2',
        semester: '2025-2026-1',
        courseName: '电子实习',
        scoreText: '良',
        credit: 2.0,
      ),
    ];

    final tenSummary = GpaCalculator.compute(
      entries,
      standard: LevelScoreStandard.njustTenLevel,
    );
    final midSummary = GpaCalculator.compute(
      entries,
      standard: LevelScoreStandard.fiveLevelMidpoint,
    );

    expect(tenSummary.gpa4Scale, closeTo(3.50, 0.01));
    expect(midSummary.gpa4Scale, closeTo(3.50, 0.01));
    expect(tenSummary.weightedAverage, closeTo(85.0, 0.01)); // (90+80)/2
    expect(midSummary.weightedAverage, closeTo(90.0, 0.01)); // (95+85)/2
    expect(
      GpaCalculator.equivalentScoreHint('良', standard: LevelScoreStandard.njustTenLevel),
      '折合 80分',
    );
    expect(
      GpaCalculator.equivalentScoreHint('良', standard: LevelScoreStandard.fiveLevelMidpoint),
      '折合 85分',
    );
  });

  test('GpaCalculator excludes two-level pass and deferred grades from GPA/avg while tracking credits and failures', () {
    final entries = [
      const ScoreEntry(
        id: '1',
        semester: '2025-2026-1',
        courseName: '数据结构',
        scoreText: '92',
        credit: 4.0,
      ),
      const ScoreEntry(
        id: '2',
        semester: '2025-2026-1',
        courseName: '形势与政策',
        scoreText: '通过',
        credit: 1.0,
      ),
      const ScoreEntry(
        id: '3',
        semester: '2025-2026-1',
        courseName: '安全教育',
        scoreText: '合格',
        credit: 1.0,
      ),
      const ScoreEntry(
        id: '4',
        semester: '2025-2026-1',
        courseName: '概率论',
        scoreText: '缓考',
        credit: 3.0,
      ),
      const ScoreEntry(
        id: '5',
        semester: '2025-2026-1',
        courseName: '大学物理实验',
        scoreText: '不及格',
        credit: 1.0,
      ),
    ];

    expect(entries[1].isPassed, isTrue);
    expect(entries[1].effectiveGpa, isNull);
    expect(entries[1].numericScore, isNull);
    expect(entries[3].isDeferred, isTrue);
    expect(entries[3].isPassed, isFalse);
    expect(entries[3].isFailed, isFalse);
    expect(entries[4].isFailed, isTrue);

    final summary = GpaCalculator.compute(entries);
    expect(summary.courseCount, 5);
    expect(summary.passedCount, 3);
    expect(summary.failedCount, 1);
    expect(summary.totalCredits, 10.0);
    expect(summary.passedCredits, 6.0); // 4 + 1 + 1
    // Only 数据结构 (92, 4cr, 4.0) and 不及格 (0, 1cr, 0.0) enter weighted avg/GPA:
    expect(summary.weightedAverage, closeTo((92 * 4 + 0 * 1) / 5, 0.01));
    expect(summary.gpa4Scale, closeTo((4.0 * 4 + 0.0 * 1) / 5, 0.01));
  });
}
