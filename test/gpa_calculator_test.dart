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
    expect(summary.totalCredits, 6.0);
    // (95*4 + 80*2) / 6 = 540 / 6 = 90.0
    expect(summary.weightedAverage, closeTo(90.0, 0.01));
    // 95 maps to 4.00 (capped), 80 maps to 3.00 => (4.0*4 + 3.0*2) / 6 = 3.67
    expect(summary.gpa4Scale, closeTo(3.67, 0.01));
    expect(entries[0].effectiveGpa, 4.0);
    expect(entries[1].effectiveGpa, 3.0);
  });

  test('GpaCalculator maps NJUST letter/Chinese levels and honors official gpa <= 4.00', () {
    const excellent = ScoreEntry(
      id: 'a',
      semester: '2025-2026-1',
      courseName: '实验',
      scoreText: '优',
      credit: 2.0,
    );
    const good = ScoreEntry(
      id: 'b',
      semester: '2025-2026-1',
      courseName: '课程设计',
      scoreText: '良',
      credit: 2.0,
    );
    const official = ScoreEntry(
      id: 'c',
      semester: '2025-2026-1',
      courseName: '大物',
      scoreText: '88',
      credit: 3.0,
      gpa: 3.85,
    );

    expect(excellent.effectiveGpa, 4.0);
    expect(good.effectiveGpa, 3.0);
    expect(official.effectiveGpa, 3.85);
    expect(
      GpaCalculator.compute([excellent, good]).gpa4Scale,
      closeTo(3.50, 0.01),
    );
  });
}
