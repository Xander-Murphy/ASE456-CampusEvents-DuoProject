import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/event_providers.dart';
import 'providers/settings_provider.dart';
import 'screens/calendar_screen.dart';
import 'screens/event_form_screen.dart';
import 'screens/events_screen.dart';
import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';
import 'services/place_search_service.dart';
import 'services/settings_repository.dart';
import 'services/sqflite_event_repository.dart';
import 'services/storage_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Events live in a local SQLite database. The first time it opens, any
  // events saved by the older SharedPreferences version are copied over.
  final repository = SqfliteEventRepository(
    migrateFrom: SharedPreferencesEventRepository(),
  );
  runApp(CampusEventPlannerApp(
    repository: repository,
    settingsRepository: SharedPreferencesSettingsRepository(),
  ));
}

/// Root widget. Storage and place search are passed in from outside
/// (Dependency Injection), so tests can run the whole app in memory.
class CampusEventPlannerApp extends StatelessWidget {
  const CampusEventPlannerApp({
    super.key,
    required this.repository,
    this.placeSearch,
    this.settingsRepository,
  });

  final EventRepository repository;

  /// Saves preferences such as the theme. Kept in memory when null, so
  /// tests don't need device plugins.
  final SettingsRepository? settingsRepository;

  /// Finds places for the map picker; OpenStreetMap search when null.
  final PlaceSearchService? placeSearch;

  static const Color _seedColor = Color(0xFF3F6FD8);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          // load() also completes events that finished while the app was
          // closed; the timer keeps checking once a minute while it's open.
          create: (_) => EventProvider(repository)
            ..load()
            ..startAutoCompleteTimer(),
        ),
        ChangeNotifierProvider(
          create: (_) => SettingsProvider(
            settingsRepository ?? InMemorySettingsRepository(),
          )..load(),
        ),
        Provider<PlaceSearchService>(
          create: (_) => placeSearch ?? NominatimPlaceSearch(),
        ),
      ],
      // Builder gives a context below the providers, so the app rebuilds
      // with the new theme as soon as the setting changes.
      child: Builder(
        builder: (context) => MaterialApp(
          title: 'Campus Event Planner',
          debugShowCheckedModeBanner: false,
          theme: _buildTheme(Brightness.light),
          darkTheme: _buildTheme(Brightness.dark),
          themeMode: context.select<SettingsProvider, ThemeMode>(
            (settings) => settings.themeMode,
          ),
          home: const MainShell(),
        ),
      ),
    );
  }

  static ThemeData _buildTheme(Brightness brightness) {
    final scheme =
        ColorScheme.fromSeed(seedColor: _seedColor, brightness: brightness);
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      appBarTheme: const AppBarTheme(centerTitle: false),
    );
  }
}

/// Describes one bottom-navigation tab. Adding a tab means adding one entry
/// to [MainShell._tabs] — the shell code itself doesn't change.
class _TabSpec {
  const _TabSpec({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.screen,
    this.showsAddButton = false,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget screen;

  /// Whether the shell's shared + button appears on this tab.
  /// (Calendar has its own so it can pre-fill the selected day.)
  final bool showsAddButton;
}

/// Bottom navigation: Home | Calendar | Events | Settings.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  static const List<_TabSpec> _tabs = [
    _TabSpec(
      label: 'Home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home,
      screen: HomeScreen(),
      showsAddButton: true,
    ),
    _TabSpec(
      label: 'Calendar',
      icon: Icons.calendar_month_outlined,
      selectedIcon: Icons.calendar_month,
      screen: CalendarScreen(),
    ),
    _TabSpec(
      label: 'Events',
      icon: Icons.list_alt_outlined,
      selectedIcon: Icons.list_alt,
      screen: EventsScreen(),
      showsAddButton: true,
    ),
    _TabSpec(
      label: 'Settings',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings,
      screen: SettingsScreen(),
    ),
  ];

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final tab = MainShell._tabs[_index];
    return Scaffold(
      // IndexedStack keeps each tab's state (search text, calendar page)
      // when switching between tabs.
      body: IndexedStack(
        index: _index,
        children: [for (final t in MainShell._tabs) t.screen],
      ),
      floatingActionButton: tab.showsAddButton
          ? FloatingActionButton(
              tooltip: 'Add event',
              onPressed: () => EventFormScreen.open(context),
              child: const Icon(Icons.add),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          for (final t in MainShell._tabs)
            NavigationDestination(
              icon: Icon(t.icon),
              selectedIcon: Icon(t.selectedIcon),
              label: t.label,
            ),
        ],
      ),
    );
  }
}
