/// The school's levels for quality development credits, as printed on the
/// transcript.
enum TranscriptLevel {
  pass(4),
  good(6),
  excellent(8);

  const TranscriptLevel(this.credits);

  final double credits;
}

/// A contest, a labour practice or an innovation project.
class TranscriptItem {
  const TranscriptItem({
    required this.name,
    this.work = '',
    this.kind = '',
    this.result = '',
    this.time = '',
  });

  final String name;

  /// The work or team that took part.
  final String work;
  final String kind;
  final String result;
  final String time;
}

class TranscriptExperiment {
  const TranscriptExperiment({
    required this.name,
    required this.projects,
    required this.hours,
    required this.average,
  });

  final String name;
  final String projects;
  final String hours;
  final String average;
}

/// One recognised activity with the hours it is worth.
class TranscriptActivity {
  const TranscriptActivity({
    required this.name,
    required this.kind,
    required this.hours,
    required this.year,
  });

  final String name;
  final String kind;
  final String hours;
  final String year;
}

class TranscriptActivities {
  const TranscriptActivities({required this.totalHours, required this.items});

  final String totalHours;
  final List<TranscriptActivity> items;
}

/// The part of the “second transcript” the app shows. The page's personal
/// details are left out on purpose.
class SecondTranscript {
  const SecondTranscript({
    required this.credits,
    required this.rating,
    this.contests = const [],
    this.labour = const [],
    this.experiments = const [],
    this.projects = const [],
    this.activities,
  });

  final double credits;
  final String rating;
  final List<TranscriptItem> contests;
  final List<TranscriptItem> labour;
  final List<TranscriptExperiment> experiments;
  final List<TranscriptItem> projects;

  /// Null when this part could not be loaded.
  final TranscriptActivities? activities;

  /// The next level to reach; null at the top.
  TranscriptLevel? get nextLevel {
    for (final level in TranscriptLevel.values) {
      if (credits < level.credits) return level;
    }
    return null;
  }

  SecondTranscript withActivities(TranscriptActivities? value) =>
      SecondTranscript(
        credits: credits,
        rating: rating,
        contests: contests,
        labour: labour,
        experiments: experiments,
        projects: projects,
        activities: value,
      );

  static const demo = SecondTranscript(
    credits: 6.5,
    rating: '良好',
    contests: [
      TranscriptItem(
        name: '示例大学生数学竞赛',
        kind: '学科竞赛',
        result: '一等奖',
        time: '2025-11',
      ),
      TranscriptItem(
        name: '示例校园歌手大赛',
        work: '示例作品',
        kind: '文化艺术比赛',
        result: '参与奖',
        time: '2025-05',
      ),
    ],
    labour: [
      TranscriptItem(name: '示例劳动岗位', kind: '示例实践基地', time: '2025-04'),
    ],
    experiments: [
      TranscriptExperiment(
        name: '示例开放实验',
        projects: '2',
        hours: '8',
        average: '90',
      ),
    ],
    projects: [
      TranscriptItem(name: '示例科研训练课题', kind: '科研训练', result: '校级'),
    ],
    activities: TranscriptActivities(
      totalHours: '104',
      items: [
        TranscriptActivity(
          name: '示例大学生数学竞赛',
          kind: '学科竞赛、一等奖',
          hours: '80',
          year: '2025',
        ),
        TranscriptActivity(
          name: '示例校园歌手大赛',
          kind: '文化艺术比赛、参与奖',
          hours: '16',
          year: '2025',
        ),
        TranscriptActivity(
          name: '示例劳动实践',
          kind: '劳动实践',
          hours: '8',
          year: '2024',
        ),
      ],
    ),
  );
}
