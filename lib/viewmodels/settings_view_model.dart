import 'package:flutter/material.dart';

import '../models/app_settings.dart';
import '../repositories/settings_repository.dart';

class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel({required SettingsRepository repository})
      : _repository = repository;

  final SettingsRepository _repository;
  AppSettings _settings = const AppSettings();

  AppSettings get settings => _settings;

  Future<void> initialize() async {
    _settings = await _repository.loadSettings();
    notifyListeners();
  }

  Future<void> update(AppSettings next) async {
    _settings = next;
    await _repository.saveSettings(next);
    notifyListeners();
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
