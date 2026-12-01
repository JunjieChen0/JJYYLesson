import 'package:flutter_test/flutter_test.dart';
import 'package:njust_schedule/models/score_entry.dart';

void main() {
  test('GpaCalculator computes 5.0/4.0 GPA, weighted average, and exclusions', () {
    final entries = [
      const ScoreEntry(
        id: '1',
        semester: '2025-2026-1',
        courseName: '高数',
        scoreText: '90',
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
    // (90*4 + 80*2) / 6 = 520 / 6 = 86.666...
    expect(summary.weightedAverage, closeTo(86.67, 0.01));
    // (4.0*4 + 3.0*2) / 6 = 22 / 6 = 3.666...
    expect(summary.gpa5Scale, closeTo(3.67, 0.01));
  });
}
