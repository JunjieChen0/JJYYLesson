/// App-wide type scale tokens.
///
/// Before these existed, the codebase used 22 distinct `fontSize` values
/// scattered across files, 8 of them below 10px (as low as 8px on the
/// timetable grid). Sub-10px text is below the comfortable reading floor on
/// a 360px-wide phone, and the app never applied `MediaQuery.textScalerOf`,
/// so users had no way to enlarge it.
///
/// The floor here is 10px: nothing may render smaller. Use these tokens
/// instead of a raw `fontSize` so the floor stays enforced in one place.
class AppTypeScale {
  const AppTypeScale._();

  /// Dense labels inside the timetable grid and time axis. This is the
  /// absolute floor — no text in the app renders below it.
  static const double micro = 10;

  /// Secondary grid text (classrooms, week ranges, break-band labels).
  static const double caption = 11;

  /// Default body text: nav labels, list rows, chip labels.
  static const double body = 12;

  /// Emphasised body: day headers, card titles.
  static const double title = 14;

  /// Section headings and large numerals.
  static const double headline = 18;
}
