import 'package:lunar/lunar.dart';

/// 法定节假日安排状态。
enum HolidayDayStatus { none, rest, work }

/// 某一公历日期对应的农历、节气、节日与法定假日信息。
class ChineseDayInfo {
  const ChineseDayInfo({
    required this.lunarMonth,
    required this.lunarDay,
    required this.yearGanZhi,
    required this.monthGanZhi,
    required this.dayGanZhi,
    required this.zodiac,
    required this.solarTerm,
    required this.festivals,
    required this.holidayName,
    required this.dayStatus,
  });

  /// 农历月名（不含"月"），如 正、冬、闰四。
  final String lunarMonth;

  /// 农历日名，如 初一、十五。
  final String lunarDay;
  final String yearGanZhi;
  final String monthGanZhi;
  final String dayGanZhi;
  final String zodiac;

  /// 当天交节的节气名，非节气日为空串。
  final String solarTerm;

  /// 当天的传统节日与公历节日（传统节日在前）。
  final List<String> festivals;

  /// 法定假日名称（休或调休上班都会给出），无则为空串。
  final String holidayName;
  final HolidayDayStatus dayStatus;

  /// 格子里能完整显示的节日名最大字数；更长的（如"全国中小学生安全教育日"）
  /// 只在详情卡片中展示。
  static const int maxCellLabelLength = 4;

  /// 格子里当前显示的是否为节日或节气（与 [cellLabel] 保持同一过滤规则）。
  bool get hasSpecialCellLabel =>
      festivals.any((f) => f.length <= maxCellLabelLength) ||
      solarTerm.isNotEmpty;

  /// 月历格子里显示的一行小字：节日 > 节气 > 农历日（初一显示月名）。
  String get cellLabel {
    for (final f in festivals) {
      if (f.length <= maxCellLabelLength) return f;
    }
    if (solarTerm.isNotEmpty) return solarTerm;
    if (lunarDay == '初一') return '$lunarMonth月';
    return lunarDay;
  }

  /// 详情卡片里的完整农历描述。
  String get fullLunarText =>
      '$yearGanZhi年【$zodiac】$lunarMonth月$lunarDay · $monthGanZhi月 $dayGanZhi日';
}

class ChineseCalendarService {
  const ChineseCalendarService._();

  /// 缓存上限（约 3 年的日期），超出后整体清空，防止翻阅万年历时无限增长。
  static const int _maxCacheSize = 1000;
  static final Map<int, ChineseDayInfo> _cache = {};

  static ChineseDayInfo dayInfo(DateTime date) {
    final key = date.year * 10000 + date.month * 100 + date.day;
    if (_cache.length >= _maxCacheSize && !_cache.containsKey(key)) {
      _cache.clear();
    }
    return _cache.putIfAbsent(key, () => _compute(date));
  }

  static ChineseDayInfo _compute(DateTime date) {
    final solar = Solar.fromYmd(date.year, date.month, date.day);
    final lunar = solar.getLunar();
    final holiday = HolidayUtil.getHolidayByYmd(
      date.year,
      date.month,
      date.day,
    );
    final status = holiday == null
        ? HolidayDayStatus.none
        : (holiday.isWork() ? HolidayDayStatus.work : HolidayDayStatus.rest);
    return ChineseDayInfo(
      lunarMonth: lunar.getMonthInChinese(),
      lunarDay: lunar.getDayInChinese(),
      yearGanZhi: lunar.getYearInGanZhi(),
      monthGanZhi: lunar.getMonthInGanZhi(),
      dayGanZhi: lunar.getDayInGanZhi(),
      zodiac: lunar.getYearShengXiao(),
      solarTerm: lunar.getJieQi(),
      festivals: [...lunar.getFestivals(), ...solar.getFestivals()],
      holidayName: holiday?.getName() ?? '',
      dayStatus: status,
    );
  }
}
