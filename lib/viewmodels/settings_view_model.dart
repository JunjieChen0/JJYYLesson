import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../repositories/settings_repository.dart';

class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel({required this._repository});

  final SettingsRepository _repository;
  AppSettings _settings = const AppSettings();

  AppSettings get settings => _settings;

  Future<void> initialize() async {
    _settings = await _repository.loadSettings();
    notifyListeners();
  }

  Future<void> update(AppSettings next) async {
    _settings = next;
    // Redraw first: writing to storage would delay what the user sees.
    notifyListeners();
    await _repository.saveSettings(next);
  }

  Future<void> setCourseColorOverride(String courseName, String? hex) async {
    final map = Map<String, String>.from(_settings.courseColorOverrides);
    if (hex == null || hex.isEmpty) {
      map.remove(courseName);
    } else {
      map[courseName] = hex;
    }
    await update(_settings.copyWith(courseColorOverrides: map));
  }

  Future<void> setThemeMode(ThemeMode mode) =>
      update(_settings.copyWith(themeMode: mode));

  Future<void> setLanguage(AppLanguage language) =>
      update(_settings.copyWith(language: language));
}
