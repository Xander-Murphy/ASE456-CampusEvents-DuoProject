import 'package:campus_event_planner/main.dart';
import 'package:campus_event_planner/services/storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('can add an event', (tester) async {
    final repository = InMemoryEventRepository();
    await tester.pumpWidget(CampusEventPlannerApp(repository: repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Club Meeting');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Events'));
    await tester.pumpAndSettle();

    expect(find.text('Club Meeting'), findsOneWidget);
    final saved = await repository.loadEvents();
    expect(saved.single.title, 'Club Meeting');
  });

  testWidgets('saving without a title shows a validation error', (tester) async {
    await tester.pumpWidget(
        CampusEventPlannerApp(repository: InMemoryEventRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter a title'), findsOneWidget);
  });
}
