import 'package:campus_event_planner/main.dart';
import 'package:campus_event_planner/models/event.dart';
import 'package:campus_event_planner/services/settings_repository.dart';
import 'package:campus_event_planner/services/storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('home shows saved upcoming events', (tester) async {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final repository = InMemoryEventRepository([
      CampusEvent.create(
        title: 'Database Class',
        start: tomorrow,
        category: EventCategory.classSession,
      ),
    ]);

    await tester.pumpWidget(CampusEventPlannerApp(repository: repository));
    await tester.pumpAndSettle();

    expect(find.text('Upcoming Events'), findsOneWidget);
    expect(find.text('Database Class'), findsWidgets);
  });

  testWidgets('creating an event from the + button saves it', (tester) async {
    final repository = InMemoryEventRepository();

    await tester.pumpWidget(CampusEventPlannerApp(repository: repository));
    await tester.pumpAndSettle();
    expect(find.text("You're all caught up"), findsOneWidget);

    await tester.tap(find.byTooltip('Add event'));
    await tester.pumpAndSettle();
    expect(find.text('New Event'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Club Meeting');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Club Meeting'), findsWidgets);
    final saved = await repository.loadEvents();
    expect(saved.single.title, 'Club Meeting');
  });

  testWidgets('saving without a title shows a validation error', (tester) async {
    await tester.pumpWidget(
        CampusEventPlannerApp(repository: InMemoryEventRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add event'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter a title'), findsOneWidget);
  });

  testWidgets('choosing Dark in Settings switches and saves the theme',
      (tester) async {
    final settings = InMemorySettingsRepository();
    await tester.pumpWidget(CampusEventPlannerApp(
      repository: InMemoryEventRepository(),
      settingsRepository: settings,
    ));
    await tester.pumpAndSettle();

    ThemeMode appThemeMode() =>
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode!;
    expect(appThemeMode(), ThemeMode.system);

    await tester.tap(find.widgetWithText(NavigationDestination, 'Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(appThemeMode(), ThemeMode.dark);
    expect(await settings.loadThemeMode(), ThemeMode.dark);
  });

  testWidgets('a saved theme is used when the app starts', (tester) async {
    await tester.pumpWidget(CampusEventPlannerApp(
      repository: InMemoryEventRepository(),
      settingsRepository: InMemorySettingsRepository(ThemeMode.light),
    ));
    await tester.pumpAndSettle();

    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.light);
  });
}
