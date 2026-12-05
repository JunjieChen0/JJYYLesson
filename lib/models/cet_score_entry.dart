import '../l10n/l10n.dart';

/// Represents a CET-4 / CET-6 or national level exam score fetched from NJUST `djkscj_list`.
class CetScoreEntry {
  const CetScoreEntry({
    required this.id,
    required this.examName,
    required this.scoreText,
    this.writtenScore = '',
    this.machineScore = '',
    this.totalScore = '',
    this.levelText = '',
    this.examDate = '',
    this.ticketNumber = '',
  });

  final String id;
  final String examName;
  final String scoreText;
  final String writtenScore;
  final String machineScore;
  final String totalScore;
  final String levelText;
  final String examDate;
  final String ticketNumber;

  double? get numericScore =>
      double.tryParse(scoreText.trim()) ??
      double.tryParse(totalScore.trim()) ??
      double.tryParse(writtenScore.trim());

  bool get isCet4 {
    final lower = examName.toLowerCase();
    return lower.contains('四级') ||
        lower.contains('cet-4') ||
        lower.contains('cet4') ||
        lower.contains('cet 4') ||
        lower.contains('英语4级');
  }

  bool get isCet6 {
    final lower = examName.toLowerCase();
    return lower.contains('六级') ||
        lower.contains('cet-6') ||
        lower.contains('cet6') ||
        lower.contains('cet 6') ||
        lower.contains('英语6级');
  }

  bool get isOral {
    final lower = examName.toLowerCase();
    return lower.contains('口语') ||
        lower.contains('口试') ||
        lower.contains('cet-set') ||
        lower.contains('set4') ||
        lower.contains('set6');
  }

  String get badgeLabel {
    if (isCet4 && isOral) return appL10n.cetBadgeCet4Oral;
    if (isCet6 && isOral) return appL10n.cetBadgeCet6Oral;
    if (isCet4) return 'CET-4';
    if (isCet6) return 'CET-6';
    return appL10n.cetBadgeOther;
  }

  bool get isPassed {
    const failWords = ['未通过', '不及格', '不合格', '缺考', '违纪'];
    final combinedLevel = '${levelText.trim()} ${scoreText.trim()}';
    if (failWords.any(combinedLevel.contains) ||
        levelText.trim().toUpperCase() == 'F' ||
        scoreText.trim().toUpperCase() == 'F') {
      return false;
    }

    final numScore = numericScore;
    if ((isCet4 || isCet6) && !isOral) {
      if (numScore != null) return numScore >= 425;
      return combinedLevel.contains('合格') || combinedLevel.contains('通过');
    }

    if (numScore != null) return numScore >= 60;
    final upperLevel = levelText.trim().toUpperCase();
    final upperScore = scoreText.trim().toUpperCase();
    const passGrades = {'A', 'A+', 'B', 'B+', 'C', 'C+'};
    if (passGrades.contains(upperLevel) || passGrades.contains(upperScore)) {
      return true;
    }
    const passWords = ['优秀', '良好', '中等', '合格', '及格', '通过'];
    return passWords.any(combinedLevel.contains);
  }

  String get statusLabel {
    final level = levelText.trim();
    if (level.isNotEmpty) return level;
    final numScore = numericScore;
    if ((isCet4 || isCet6) && !isOral && numScore != null) {
      return isPassed ? appL10n.cetPassed425 : appL10n.cetFailed425;
    }
    return isPassed ? appL10n.cetPassed : appL10n.cetFailed;
  }

  CetScoreEntry copyWith({
    String? id,
    String? examName,
    String? scoreText,
    String? writtenScore,
    String? machineScore,
    String? totalScore,
    String? levelText,
    String? examDate,
    String? ticketNumber,
  }) {
    return CetScoreEntry(
      id: id ?? this.id,
      examName: examName ?? this.examName,
      scoreText: scoreText ?? this.scoreText,
      writtenScore: writtenScore ?? this.writtenScore,
      machineScore: machineScore ?? this.machineScore,
      totalScore: totalScore ?? this.totalScore,
      levelText: levelText ?? this.levelText,
      examDate: examDate ?? this.examDate,
      ticketNumber: ticketNumber ?? this.ticketNumber,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'examName': examName,
        'scoreText': scoreText,
        'writtenScore': writtenScore,
        'machineScore': machineScore,
        'totalScore': totalScore,
        'levelText': levelText,
        'examDate': examDate,
        'ticketNumber': ticketNumber,
      };

  factory CetScoreEntry.fromJson(Map<String, dynamic> json) {
    return CetScoreEntry(
      id: (json['id'] as String?) ?? '',
      examName: (json['examName'] as String?) ?? '',
      scoreText: (json['scoreText'] as String?) ?? '',
      writtenScore: (json['writtenScore'] as String?) ?? '',
      machineScore: (json['machineScore'] as String?) ?? '',
      totalScore: (json['totalScore'] as String?) ?? '',
      levelText: (json['levelText'] as String?) ?? '',
      examDate: (json['examDate'] as String?) ?? '',
      ticketNumber: (json['ticketNumber'] as String?) ?? '',
    );
  }
}

class CetScoreSummary {
  const CetScoreSummary({
    required this.bestCet4,
    required this.bestCet6,
    required this.totalCount,
  });

  final CetScoreEntry? bestCet4;
  final CetScoreEntry? bestCet6;
  final int totalCount;

  static const CetScoreSummary empty = CetScoreSummary(
    bestCet4: null,
    bestCet6: null,
    totalCount: 0,
  );

  static CetScoreSummary compute(Iterable<CetScoreEntry> entries) {
    CetScoreEntry? bestCet4;
    CetScoreEntry? bestCet6;
    var count = 0;

    for (final entry in entries) {
      count++;
      if (entry.isCet4 && !entry.isOral) {
        final cur = entry.numericScore ?? -1;
        final prev = bestCet4?.numericScore ?? -1;
        if (bestCet4 == null || cur > prev) {
          bestCet4 = entry;
        }
      } else if (entry.isCet6 && !entry.isOral) {
        final cur = entry.numericScore ?? -1;
        final prev = bestCet6?.numericScore ?? -1;
        if (bestCet6 == null || cur > prev) {
          bestCet6 = entry;
        }
      }
    }

    if (count == 0) return empty;
    return CetScoreSummary(
      bestCet4: bestCet4,
      bestCet6: bestCet6,
      totalCount: count,
    );
  }
}
