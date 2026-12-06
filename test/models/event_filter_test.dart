import 'package:campus_event_planner/models/event.dart';
import 'package:campus_event_planner/models/event_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 9, 15, 12);

  final lecture = CampusEvent.create(
    title: 'Database Class',
    start: DateTime(2026, 9, 16, 10),
    category: EventCategory.classSession,
    location: 'Engineering 204',
  );
  final club = CampusEvent.create(
    title: 'Robotics Club',
    start: DateTime(2026, 9, 16, 16),
    category: EventCategory.club,
    description: 'Build night for the regional competition',
  );
  final pastHomework = CampusEvent.create(
    title: 'Essay draft',
    start: DateTime(2026, 9, 10, 23),
    category: EventCategory.assignment,
  ).copyWith(isCompleted: true);

  final all = [lecture, club, pastHomework];

  group('SearchFilter', () {
    test('matches title, location and description, ignoring case', () {
      expect(SearchFilter('database').apply(all), [lecture]);
      expect(SearchFilter('ENGINEERING').apply(all), [lecture]);
      expect(SearchFilter('regional').apply(all), [club]);
    });

    test('an empty query matches everything', () {
      expect(SearchFilter('   ').apply(all), all);
    });
  });

  group('CategoryFilter', () {
    test('keeps only selected categories', () {
      expect(
        CategoryFilter({EventCategory.club, EventCategory.assignment}).apply(all),
        [club, pastHomework],
      );
    });

    test('an empty selection matches everything', () {
      expect(CategoryFilter({}).apply(all), all);
    });
  });

  group('CompletionFilter', () {
    test('upcoming excludes completed and past events', () {
      expect(CompletionFilter(CompletionStatus.upcoming, now: now).apply(all),
          [lecture, club]);
    });

    test('completed keeps only completed events', () {
      expect(CompletionFilter(CompletionStatus.completed).apply(all),
          [pastHomework]);
    });
  });

  test('DateRangeFilter is inclusive of from and exclusive of to', () {
    final filter = DateRangeFilter(
      from: DateTime(2026, 9, 16, 10),
      to: DateTime(2026, 9, 16, 16),
    );
    expect(filter.apply(all), [lecture]);
  });

  test('AllOfFilter combines filters with AND', () {
    final filter = AllOfFilter([
      CategoryFilter({EventCategory.classSession, EventCategory.club}),
      SearchFilter('club'),
      CompletionFilter(CompletionStatus.upcoming, now: now),
    ]);
    expect(filter.apply(all), [club]);
  });
}
