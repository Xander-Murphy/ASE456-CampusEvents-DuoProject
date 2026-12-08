import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where app preferences (not events) are saved and loaded from.
///
/// Like [EventRepository], the rest of the app depends on this abstraction
/// rather than on a storage library (Dependency Inversion), so tests can use
/// [InMemorySettingsRepository] and the storage can change later without
/// touching the UI.
abstract interface class SettingsRepository {
  /// The saved theme choice, or null if the student never picked one.
  Future<ThemeMode?> loadThemeMode();

  Future<void> saveThemeMode(ThemeMode mode);
}

/// Keeps preferences in SharedPreferences. A single small value doesn't
/// need the events database.
class SharedPreferencesSettingsRepository implements SettingsRepository {
  static const String _themeModeKey = 'theme_mode';

  @override
  Future<ThemeMode?> loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_themeModeKey);
    // Unknown or missing values fall back to null ("use the default").
    for (final mode in ThemeMode.values) {
      if (mode.name == stored) return mode;
    }
    return null;
  }

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeModeKey, mode.name);
  }
}

/// Keeps preferences in memory only. Used by tests.
class InMemorySettingsRepository implements SettingsRepository {
  InMemorySettingsRepository([this._themeMode]);

  ThemeMode? _themeMode;

  @override
  Future<ThemeMode?> loadThemeMode() async => _themeMode;

  @override
  Future<void> saveThemeMode(ThemeMode mode) async => _themeMode = mode;
}
