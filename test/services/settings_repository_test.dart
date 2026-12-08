import 'package:campus_event_planner/services/settings_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SharedPreferencesSettingsRepository', () {
    test('returns null when nothing was saved', () async {
      SharedPreferences.setMockInitialValues({});
      expect(
          await SharedPreferencesSettingsRepository().loadThemeMode(), isNull);
    });

    test('saved theme loads back', () async {
      SharedPreferences.setMockInitialValues({});
      final repository = SharedPreferencesSettingsRepository();

      for (final mode in ThemeMode.values) {
        await repository.saveThemeMode(mode);
        expect(await repository.loadThemeMode(), mode);
      }
    });

    test('an unknown stored value is ignored', () async {
      SharedPreferences.setMockInitialValues({'theme_mode': 'purple'});
      expect(
          await SharedPreferencesSettingsRepository().loadThemeMode(), isNull);
    });
  });
}
