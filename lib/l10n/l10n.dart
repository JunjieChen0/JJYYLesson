import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

/// Fallback used when no [AppLocalizations] delegate is registered above the
/// widget (e.g. widget tests that pump a bare `MaterialApp`).
final AppLocalizations _fallback = lookupAppLocalizations(const Locale('zh'));

/// Current app strings for code without a [BuildContext] (models, view
/// models). Refreshed by `MaterialApp.builder` whenever the locale changes;
/// Chinese until the app has built (e.g. in unit tests).
AppLocalizations appL10n = _fallback;

extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this) ?? _fallback;
}

extension AppLocalizationsWeekdays on AppLocalizations {
  /// `周一` / `Mon` for ISO weekday 1..7.
  String weekdayShort(int weekday) => switch (weekday) {
        1 => weekdayShort1,
        2 => weekdayShort2,
        3 => weekdayShort3,
        4 => weekdayShort4,
        5 => weekdayShort5,
        6 => weekdayShort6,
        _ => weekdayShort7,
      };

  /// `一` / `Mon` for compact weekday chips.
  String weekdayChip(int weekday) => switch (weekday) {
        1 => weekdayChip1,
        2 => weekdayChip2,
        3 => weekdayChip3,
        4 => weekdayChip4,
        5 => weekdayChip5,
        6 => weekdayChip6,
        _ => weekdayChip7,
      };

  /// Display name for one of the 7 course category keys (`专业课`, …);
  /// unknown keys are shown as-is.
  String courseCategory(String category) => switch (category) {
        '专业课' => categoryMajor,
        '数理基础' => categoryMathScience,
        '实验实践' => categoryLab,
        '外语' => categoryForeignLanguage,
        '思政' => categoryPolitics,
        '通识素质' => categoryGeneral,
        '体育' => categoryPe,
        _ => category,
      };
}

/// Maps the OS locale to an app locale: English for English systems,
/// Simplified Chinese for everything else.
Locale resolveSystemLocale(Locale? deviceLocale) =>
    deviceLocale?.languageCode == 'en'
        ? const Locale('en', 'US')
        : const Locale('zh', 'CN');
