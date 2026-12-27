import '../models/agenda_models.dart';

/// What was understood of a line like “明天下午3点 交实验报告”.
class AgendaPhrase {
  const AgendaPhrase({
    required this.title,
    required this.day,
    this.time,
    this.repeat = AgendaRepeat.none,
    this.remindMinutes,
  });

  final String title;
  final DateTime day;
  final ({int hour, int minute})? time;
  final AgendaRepeat repeat;

  /// Only when the line says so.
  final int? remindMinutes;

  DateTime get due => DateTime(
        day.year,
        day.month,
        day.day,
        time?.hour ?? 0,
        time?.minute ?? 0,
      );
}

/// Reads the date, time, repetition and reminder out of [text]; the rest is
/// the title. Without a date the task is for [fallbackDay].
AgendaPhrase parseAgendaPhrase(
  String text, {
  required DateTime now,
  required DateTime fallbackDay,
}) =>
    _PhraseReader(text, now, fallbackDay).read();

/// Takes one part after the other out of the text.
class _PhraseReader {
  _PhraseReader(this._source, this._now, this._fallbackDay)
      : _rest = _halfWidth(_source);

  static const _cn = '零〇一二两三四五六七八九十';
  static const _number = '(?:\\d{1,2}|[$_cn]{1,3})';

  /// Of days or minutes from now, which can be more.
  static const _amount = '(?<!\\d)(?:\\d{1,3}|[$_cn]{1,3})';
  static const _week = '(?:周|星期|礼拜)';
  static const _weekday = '[一二三四五六日天]';

  /// “周一起” and “周日报” do not name a day; “周一三五” names several.
  static const _weekdayEnd = '(?![一二三四五六日天、和起直些报常])';
  static const _before = r'(?:截止(?:到|至)?|在|于)?\s*';
  static const _after = r'\s*(?:之前|以前|前(?![端往台期沿置面])|截止)?';
  static const _periods = '凌晨|清晨|早上|早晨|上午|中午|下午|傍晚|晚上|夜里';

  /// What tells a day from a time or an amount: “5月 3点”, “3月 100元”.
  static const _dayEnd = r'(?!\d|\s*(?:[点:：元个]|[ap]m\b|\.\d))';

  /// “3号楼” is not a day.
  static const _notAPlace = '(?![楼院线门馆机室教柜桌])';

  /// “每晚上课” is about a class, “每晚上9点” about the evening.
  static const _partOfDay = '([早晚])(?:上(?!课(?!设)|班(?![会级])|'
      '学(?![习生术期院校科])|网(?!球)|床|自习))?';
  static const _enWeekdays = 'mon|tue|wed|thu|fri|sat|sun';
  static const _enWeekday = '($_enWeekdays)[a-z]*';

  /// When only the part of the day is given.
  static const _periodHours = {
    '凌晨': 1,
    '清晨': 7,
    '早上': 8,
    '早晨': 8,
    '上午': 9,
    '中午': 12,
    '下午': 14,
    '傍晚': 18,
    '晚上': 20,
    '夜里': 22,
  };

  final String _source;
  final DateTime _now;
  final DateTime _fallbackDay;
  String _rest;

  DateTime? _day;
  ({int hour, int minute})? _time;
  AgendaRepeat _repeat = AgendaRepeat.none;
  int? _remindMinutes;

  /// Whether a past time moves the day on, and by how many days.
  int? _step;

  DateTime get _today => agendaDay(_now);

  AgendaPhrase read() {
    _readReminder();
    if (!_readDelay()) {
      _readRepeat();
      if (_day == null) _readDate();
      _readTime();
    }
    return AgendaPhrase(
      title: _title(),
      day: _finalDay(),
      time: _time,
      repeat: _repeat,
      remindMinutes: _remindMinutes,
    );
  }

  /// Removes the first match that [use] accepts.
  bool _take(String pattern, bool Function(RegExpMatch match) use) {
    final regExp = RegExp(pattern, caseSensitive: false);
    for (final match in regExp.allMatches(_rest)) {
      if (!use(match)) continue;
      _rest = _rest.replaceRange(match.start, match.end, ' ');
      return true;
    }
    return false;
  }

  bool _takeDay(String pattern, DateTime? Function(RegExpMatch match) dayOf) =>
      _take(pattern, (match) {
        final day = dayOf(match);
        if (day != null) _day = day;
        return day != null;
      });

  void _readReminder() {
    _take(
      '提前\\s*(半|$_number)\\s*个?\\s*(分钟|小时|天)\\s*提醒我?',
      (match) {
        final unit = switch (match[2]) { '分钟' => 1, '小时' => 60, _ => 1440 };
        _remindMinutes =
            match[1] == '半' ? unit ~/ 2 : _numberOf(match[1]!) * unit;
        return true;
      },
    );
    _take(r'^\s*(?:记得)?提醒我', (_) {
      _remindMinutes ??= 0;
      return true;
    });
  }

  /// “半小时后”.
  bool _readDelay() => _take(
        '(半|$_amount)\\s*个?\\s*(分钟|小时|钟头)\\s*(?:之|以)?后',
        (match) {
          final unit = match[2] == '分钟' ? 1 : 60;
          final minutes =
              match[1] == '半' ? unit ~/ 2 : _numberOf(match[1]!) * unit;
          final due = DateTime(
            _now.year,
            _now.month,
            _now.day,
            _now.hour,
            _now.minute + minutes,
          );
          _day = agendaDay(due);
          _time = (hour: due.hour, minute: due.minute);
          return true;
        },
      );

  void _readRepeat() {
    bool weekly(AgendaRepeat repeat, String? weekday) {
      _repeat = repeat;
      if (weekday != null) {
        _day = _comingWeekday(_weekdayNumber(weekday));
        _step = repeat.days;
      }
      return true;
    }

    const every = '(?:每隔一|每两|每2)个?$_week|隔周|双周';
    _take(
          '(?:$every)的?$_week?($_weekday)$_weekdayEnd$_after',
          (match) => weekly(AgendaRepeat.biweekly, match[1]),
        ) ||
        _take(
          '(?:$every)(?!$_weekday)',
          (_) => weekly(AgendaRepeat.biweekly, null),
        ) ||
        _take(
          '每个?$_week($_weekday)$_weekdayEnd$_after',
          (match) => weekly(AgendaRepeat.weekly, match[1]),
        ) ||
        _take(
          '每个?$_week(?!$_weekday)',
          (_) => weekly(AgendaRepeat.weekly, null),
        ) ||
        _take('每天|每日(?!$_week)|天天|\\bevery\\s*day\\b|\\bdaily\\b', (_) {
          _repeat = AgendaRepeat.daily;
          return true;
        }) ||
        _take('\\bevery\\s+other\\s+(?:week\\b|$_enWeekday\\b)',
            (match) =>
                (match[1] == null || _isEnglishWeekday(match)) &&
                weekly(AgendaRepeat.biweekly, match[1])) ||
        _take('\\b(?:every\\s+(?:week\\b|$_enWeekday\\b)|weekly\\b)',
            (match) =>
                (match[1] == null || _isEnglishWeekday(match)) &&
                weekly(AgendaRepeat.weekly, match[1]));
    // “每晚” is every day and a part of it.
    _rest = _rest.replaceFirstMapped(RegExp('每$_partOfDay'), (match) {
      _repeat = AgendaRepeat.daily;
      return ' ${match[1]}上';
    });
  }

  void _readDate() {
    // Keep the part of the day for the time.
    _rest = _rest.replaceFirstMapped(
      RegExp('(今|明|后天|昨)$_partOfDay'),
      (match) => '${switch (match[1]) {
        '今' => '今天',
        '明' => '明天',
        final other => other,
      }}${match[2]}上',
    );
    final hasTeachingWeek = RegExp('第\\s*$_number\\s*周').hasMatch(_rest);
    _takeDay(
          '$_before(\\d{4})\\s*[年/-]\\s*(\\d{1,2})\\s*[月/-]\\s*(\\d{1,2})'
          '(?:\\s*[日号]|(?<=[/-]\\s*\\d{1,2})(?!\\d)|$_dayEnd)$_after',
          (match) {
            final month = int.parse(match[2]!);
            return month < 1 || month > 12
                ? null
                : _validDay(int.parse(match[1]!), month, int.parse(match[3]!));
          },
        ) ||
        _takeDay(
          '$_before($_number)\\s*月\\s*($_number)'
          '(?:\\s*[日号]|(?![$_cn])$_dayEnd)$_after',
          (match) => _nextYearly(_numberOf(match[1]!), _numberOf(match[2]!)),
        ) ||
        _takeDay(
          '$_before(?<![\\d/])(\\d{1,2})/(\\d{1,2})(?![\\d/])$_after',
          (match) => _nextYearly(int.parse(match[1]!), int.parse(match[2]!)),
        ) ||
        _takeDay(
          '$_before下个?月\\s*($_number)\\s*[日号]$_after',
          (match) =>
              _validDay(_now.year, _now.month + 1, _numberOf(match[1]!)),
        ) ||
        _takeDay(
          '$_before(?:本|这个?)月\\s*($_number)\\s*[日号]$_notAPlace$_after',
          (match) => _validDay(_now.year, _now.month, _numberOf(match[1]!)),
        ) ||
        _takeDay(
          '$_before(?<!月\\s*)(?<![第\\d$_cn])'
          '($_number)\\s*[日号]$_notAPlace$_after',
          (match) => _nextMonthly(_numberOf(match[1]!)),
        ) ||
        _takeDay(
          '($_amount)\\s*天\\s*(?:之|以)?后$_after',
          (match) => _inDays(_numberOf(match[1]!)),
        ) ||
        _takeDay(
          '($_amount)\\s*个?$_week\\s*(?:之|以)?后$_after',
          (match) => _inDays(_numberOf(match[1]!) * 7),
        ) ||
        _takeDay('$_before(大后天|后天|明天|明日|今天|今日)$_after', (match) {
          return _inDays(switch (match[1]) {
            '大后天' => 3,
            '后天' => 2,
            '明天' || '明日' => 1,
            _ => 0,
          });
        }) ||
        _takeDay('\\b(?:by\\s+|on\\s+)?(today|tomorrow)\\b',
            (match) => _inDays(match[1]!.toLowerCase() == 'today' ? 0 : 1)) ||
        !hasTeachingWeek && _readWeekday();
  }

  bool _readWeekday() =>
      _takeDay(
        '$_before(下下|下|这|本)?个?$_week(末|$_weekday)$_weekdayEnd$_after',
        (match) => _weekdayOf(
          match[1],
          match[2] == '末' ? DateTime.saturday : _weekdayNumber(match[2]!),
          isPlain: _isApart(match) ||
              !RegExp('[\\d$_cn]').hasMatch(_rest[match.start - 1]),
        ),
      ) ||
      _takeDay(
        '\\b(?:by\\s+|on\\s+)?(next\\s+)?$_enWeekday\\b',
        (match) => _isEnglishWeekday(match)
            ? _weekdayOf(
                match[1] == null ? null : '下',
                _weekdayNumber(match[2]!),
                isPlain: true,
              )
            : null,
      );

  /// Whether something in [match] keeps it from belonging to the word before.
  static bool _isApart(RegExpMatch match) =>
      match.start == 0 || match[0]!.startsWith(RegExp(r'\s|截止|在|于'));

  /// “monitor” is not a Monday.
  static bool _isEnglishWeekday(RegExpMatch match) => RegExp(
        '(?:mon|tues?|wed|wednes|thu|thurs?|fri|sat|satur|sun)(?:day)?\$',
        caseSensitive: false,
      ).hasMatch(match[0]!);

  DateTime? _weekdayOf(String? which, int weekday, {required bool isPlain}) {
    // “三周一” counts weeks.
    if (!isPlain) return null;
    if (which == null) {
      _step = 7;
      return _comingWeekday(weekday);
    }
    final weeks = switch (which) { '下下' => 2, '下' => 1, _ => 0 };
    return _inDays(weekday - _now.weekday + weeks * 7);
  }

  void _readTime() {
    const period = '($_periods|早|晚)?\\s*';
    const minute = '(半|一刻|三刻|\\d{2}分?|\\d分|[$_cn]{2,3}分?|[$_cn]分)?';
    _take(
          '$_before$period($_number)\\s*点(?:钟|整)?$minute'
          '(?!建议|意见|要求|问题|内容)$_after',
          _useClock,
        ) ||
        _take(
          '\\b(?:at\\s+|by\\s+)?(?<![\\d:])(\\d{1,2})(?::(\\d{2}))?'
          '\\s*(am|pm)\\b',
          (match) {
            final hour = int.parse(match[1]!);
            final minute = int.parse(match[2] ?? '0');
            if (hour < 1 || hour > 12 || minute > 59) return false;
            final isPm = match[3]!.toLowerCase() == 'pm';
            _time = (hour: hour % 12 + (isPm ? 12 : 0), minute: minute);
            return true;
          },
        ) ||
        _take(
          '$_before$period(?<!\\d)(\\d{1,2}):(\\d{2})(?!\\d)$_after',
          _useClock,
        ) ||
        _take('$_before($_periods)$_after', (match) {
          _time = (hour: _periodHours[match[1]]!, minute: 0);
          return true;
        });
  }

  bool _useClock(RegExpMatch match) {
    final period = match[1];
    final hourText = match[2]!;
    final minuteText = match[3]?.replaceFirst('分', '');
    // “快一点”, “晚一点”.
    final isLoose = period == '早' ||
        period == '晚' ||
        period == null && !_isApart(match);
    if (hourText == '一' && minuteText == null && isLoose) return false;

    var hour = _numberOf(hourText);
    final minute = switch (minuteText) {
      null => 0,
      '半' => 30,
      '一刻' => 15,
      '三刻' => 45,
      final text => _numberOf(text),
    };
    if (hour > 24 || minute > 59) return false;

    switch (period) {
      case '下午' || '傍晚' || '晚上' || '晚' || '夜里':
        if (hour == 12 && period != '下午') {
          hour = 24;
        } else if (hour < 12 && !(period == '夜里' && hour < 6)) {
          hour += 12;
        }
      case '中午':
        if (hour < 4) hour += 12;
      case null:
        final isPast = _isToday &&
            DateTime(_now.year, _now.month, _now.day, hour, minute)
                .isBefore(_now);
        // “3点” is in the afternoon, and so is “8点” once the morning is over.
        if (!hourText.startsWith('0') &&
            (hour >= 1 && hour < 7 || hour >= 7 && hour < 12 && isPast)) {
          hour += 12;
        }
      default:
        if (period == '凌晨' && hour == 12) hour = 0;
    }
    // Midnight still belongs to the day that ends.
    _time = hour >= 24
        ? (hour: 23, minute: 59)
        : (hour: hour, minute: minute);
    return true;
  }

  bool get _isToday => agendaDaysBetween(_day ?? _fallbackDay, _now) == 0;

  DateTime _finalDay() {
    final day = _day ?? agendaDay(_fallbackDay);
    final time = _time;
    final step = _day == null ? 1 : _step;
    if (time == null || step == null || !_isToday) return day;
    final due =
        DateTime(day.year, day.month, day.day, time.hour, time.minute);
    return due.isBefore(_now)
        ? DateTime(day.year, day.month, day.day + step)
        : day;
  }

  String _title() {
    final title = _rest
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceFirst(RegExp(r'^[\s,，。;；:：、\-]+'), '')
        .replaceFirst(RegExp(r'^的'), '')
        .replaceFirst(RegExp(r'^(?:我?要)(?=[交做写去还考开])'), '')
        .replaceFirst(RegExp(r'[\s,，。;；:：、\-]+$'), '');
    return title.isEmpty ? _source.trim() : title;
  }

  DateTime _inDays(int days) =>
      DateTime(_now.year, _now.month, _now.day + days);

  DateTime _comingWeekday(int weekday) =>
      _inDays((weekday - _now.weekday) % 7);

  /// Null when there is no such day.
  static DateTime? _validDay(int year, int month, int day) {
    final date = DateTime(year, month, day);
    return day >= 1 && date.day == day ? date : null;
  }

  DateTime? _nextYearly(int month, int day) {
    if (month < 1 || month > 12) return null;
    final date = _validDay(_now.year, month, day);
    return date != null && date.isBefore(_today)
        ? _validDay(_now.year + 1, month, day)
        : date;
  }

  DateTime? _nextMonthly(int day) {
    final date = _validDay(_now.year, _now.month, day);
    return date == null || date.isBefore(_today)
        ? _validDay(_now.year, _now.month + 1, day)
        : date;
  }

  static int _weekdayNumber(String name) {
    if (name == '天') return DateTime.sunday;
    final chinese = '一二三四五六日'.indexOf(name);
    return chinese >= 0
        ? chinese + 1
        : _enWeekdays.split('|').indexOf(name.toLowerCase()) + 1;
  }

  /// Up to 99: “12”, “十二”, “二十三”.
  static int _numberOf(String text) {
    if (int.tryParse(text) case final number?) return number;
    int digit(String char) => switch (char) {
          '零' || '〇' => 0,
          '两' => 2,
          _ => '一二三四五六七八九'.indexOf(char) + 1,
        };
    final ten = text.indexOf('十');
    if (ten < 0) return digit(text[text.length - 1]);
    final tens = ten == 0 ? 1 : digit(text[ten - 1]);
    return tens * 10 + (ten == text.length - 1 ? 0 : digit(text[ten + 1]));
  }

  static String _halfWidth(String text) => String.fromCharCodes([
        for (final unit in text.codeUnits)
          unit >= 0xFF10 && unit <= 0xFF19 || unit == 0xFF1A
              ? unit - 0xFEE0
              : unit == 0x3000
                  ? 0x20
                  : unit,
      ]);
}
