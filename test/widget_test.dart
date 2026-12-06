import 'package:campus_event_planner/main.dart';
import 'package:campus_event_planner/models/event.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Event converts to and from a map', () {
    Event event = Event(
      title: 'Database Class',
      date: DateTime(2026, 9, 15, 10),
      category: 'Class',
      location: 'Room 204',
    );

    Event copy = Event.fromMap(event.toMap());

    expect(copy.title, 'Database Class');
    expect(copy.date, DateTime(2026, 9, 15, 10));
    expect(copy.category, 'Class');
    expect(copy.location, 'Room 204');
    expect(copy.completed, false);
  });

  testWidgets('can add an event', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Club Meeting');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Events'));
    await tester.pumpAndSettle();

    expect(find.text('Club Meeting'), findsOneWidget);
  });
}
