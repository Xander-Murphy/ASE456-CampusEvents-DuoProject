import 'package:flutter/material.dart';

import '../services/settings_repository.dart';

/// Holds the student's app preferences and tells the app when they change.
///
/// * Single Responsibility — preferences only; events stay in EventProvider.
/// * Dependency Inversion — saving goes through a [SettingsRepository].
/// * Encapsulation — the theme can only be changed through [setThemeMode],
///   which also saves it.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider(this._repository);

  /// Follow the phone's light/dark setting until the student chooses.
  static const ThemeMode defaultThemeMode = ThemeMode.system;

  final SettingsRepository _repository;
  ThemeMode _themeMode = defaultThemeMode;

  ThemeMode get themeMode => _themeMode;

  Future<void> load() async {
    try {
      final saved = await _repository.loadThemeMode();
      if (saved != null && saved != _themeMode) {
        _themeMode = saved;
        notifyListeners();
      }
    } catch (e) {
      // A broken preference shouldn't stop the app; keep the default.
      debugPrint('SettingsProvider.load failed: $e');
    }
  }

  /// Applies [mode] right away, then saves it for next time.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    try {
      await _repository.saveThemeMode(mode);
    } catch (e) {
      debugPrint('SettingsProvider save failed: $e');
    }
  }
}
