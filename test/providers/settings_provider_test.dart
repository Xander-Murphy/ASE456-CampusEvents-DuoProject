import 'package:campus_event_planner/providers/settings_provider.dart';
import 'package:campus_event_planner/services/settings_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// A repository that always fails, to check the provider copes.
class _BrokenSettingsRepository implements SettingsRepository {
  @override
  Future<ThemeMode?> loadThemeMode() async => throw Exception('disk error');

  @override
  Future<void> saveThemeMode(ThemeMode mode) async =>
      throw Exception('disk error');
}

void main() {
  group('SettingsProvider', () {
    test('follows the system theme until a choice is made', () async {
      final provider = SettingsProvider(InMemorySettingsRepository());
      await provider.load();
      expect(provider.themeMode, ThemeMode.system);
    });

    test('load reads the saved theme and notifies listeners', () async {
      final provider =
          SettingsProvider(InMemorySettingsRepository(ThemeMode.dark));
      var notified = 0;
      provider.addListener(() => notified++);

      await provider.load();

      expect(provider.themeMode, ThemeMode.dark);
      expect(notified, 1);
    });

    test('setThemeMode applies, saves and notifies', () async {
      final repository = InMemorySettingsRepository();
      final provider = SettingsProvider(repository);
      var notified = 0;
      provider.addListener(() => notified++);

      await provider.setThemeMode(ThemeMode.light);

      expect(provider.themeMode, ThemeMode.light);
      expect(await repository.loadThemeMode(), ThemeMode.light);
      expect(notified, 1);
    });

    test('choosing the current theme again does nothing', () async {
      final provider = SettingsProvider(InMemorySettingsRepository());
      var notified = 0;
      provider.addListener(() => notified++);

      await provider.setThemeMode(ThemeMode.system);

      expect(notified, 0);
    });

    test('storage errors keep the app usable', () async {
      final provider = SettingsProvider(_BrokenSettingsRepository());

      await provider.load();
      expect(provider.themeMode, ThemeMode.system);

      await provider.setThemeMode(ThemeMode.dark);
      expect(provider.themeMode, ThemeMode.dark);
    });
  });
}
