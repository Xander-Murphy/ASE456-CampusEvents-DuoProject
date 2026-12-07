import 'package:campus_event_planner/models/event.dart';
import 'package:campus_event_planner/models/geo_point.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime(2026, 9, 15, 10);

  group('CampusEvent.create', () {
    test('trims text and generates unique ids', () {
      final a = CampusEvent.create(
        title: '  Database Class  ',
        start: start,
        category: EventCategory.classSession,
        location: ' Room 204 ',
      );
      final b = CampusEvent.create(
        title: 'Club Meeting',
        start: start,
        category: EventCategory.club,
      );

      expect(a.title, 'Database Class');
      expect(a.location, 'Room 204');
      expect(a.id, isNot(b.id));
      expect(a.isCompleted, isFalse);
    });

    test('rejects a blank title', () {
      expect(
        () => CampusEvent.create(
            title: '   ', start: start, category: EventCategory.personal),
        throwsArgumentError,
      );
    });

    test('rejects an end time before the start time', () {
      expect(
        () => CampusEvent.create(
          title: 'Backwards',
          start: start,
          end: start.subtract(const Duration(hours: 1)),
          category: EventCategory.personal,
        ),
        throwsArgumentError,
      );
    });
  });

  group('copyWith', () {
    final event = CampusEvent.create(
      title: 'Exam',
      start: start,
      end: start.add(const Duration(hours: 2)),
      category: EventCategory.assignment,
    );

    test('keeps the id and changes only the given fields', () {
      final done = event.copyWith(isCompleted: true);
      expect(done.id, event.id);
      expect(done.isCompleted, isTrue);
      expect(done.title, event.title);
    });

    test('clearEnd removes the end time', () {
      expect(event.copyWith(clearEnd: true).end, isNull);
    });
  });

  test('JSON round trip produces an equal event', () {
    final event = CampusEvent.create(
      title: 'Hackathon',
      start: start,
      end: start.add(const Duration(hours: 3)),
      category: EventCategory.campus,
      location: 'Student Union',
      description: 'Bring a laptop',
    ).copyWith(isCompleted: true);

    expect(CampusEvent.fromJson(event.toJson()), event);
  });

  test('events saved by the earlier version still load', () {
    final legacy = {
      'title': 'Club Meeting',
      'date': '2026-09-16T16:00:00.000',
      'category': 'Club',
      'location': 'Student Union',
      'description': '',
      'completed': true,
    };

    final event = CampusEvent.fromJson(legacy);

    expect(event.title, 'Club Meeting');
    expect(event.start, DateTime(2026, 9, 16, 16));
    expect(event.category, EventCategory.club);
    expect(event.isCompleted, isTrue);
    expect(event.id, isNotEmpty);
  });

  test('unknown category names fall back to personal', () {
    expect(EventCategory.fromName('not-a-category'), EventCategory.personal);
    expect(EventCategory.fromName(null), EventCategory.personal);
  });

  group('date helpers', () {
    final event = CampusEvent.create(
        title: 'Lab', start: start, category: EventCategory.classSession);

    test('occursOn matches the same calendar day only', () {
      expect(event.occursOn(DateTime(2026, 9, 15, 23, 59)), isTrue);
      expect(event.occursOn(DateTime(2026, 9, 16)), isFalse);
    });

    test('isUpcoming is false once the event has passed or is completed', () {
      expect(event.isUpcoming(DateTime(2026, 9, 14)), isTrue);
      expect(event.isUpcoming(DateTime(2026, 9, 16)), isFalse);
      expect(event.copyWith(isCompleted: true).isUpcoming(DateTime(2026, 9, 14)),
          isFalse);
    });
  });

  group('shouldAutoComplete', () {
    final talk = CampusEvent.create(
        title: 'Guest talk', start: start, category: EventCategory.campus);

    test('waits until an hour after the event', () {
      expect(talk.shouldAutoComplete(start.add(const Duration(minutes: 59))),
          isFalse);
      expect(talk.shouldAutoComplete(start.add(const Duration(minutes: 61))),
          isTrue);
    });

    test('counts from the end time when there is one', () {
      final hackathon = talk.copyWith(end: start.add(const Duration(hours: 3)));
      expect(
          hackathon.shouldAutoComplete(start.add(const Duration(hours: 2))),
          isFalse);
      expect(
          hackathon.shouldAutoComplete(
              start.add(const Duration(hours: 4, minutes: 1))),
          isTrue);
    });

    test('never auto-completes assignments', () {
      final essay = talk.copyWith(category: EventCategory.assignment);
      expect(essay.shouldAutoComplete(start.add(const Duration(days: 2))),
          isFalse);
    });

    test('leaves events the student changed by hand alone', () {
      final reopened = talk.copyWith(changedByUser: true);
      expect(reopened.shouldAutoComplete(start.add(const Duration(days: 2))),
          isFalse);
    });
  });

  group('map location', () {
    const library = GeoPoint(39.0315, -84.4652);
    final event = CampusEvent.create(
      title: 'Study group',
      start: start,
      category: EventCategory.club,
      location: 'Library, Room 3',
      coordinates: library,
    );

    test('coordinates survive a JSON round trip', () {
      final copy = CampusEvent.fromJson(event.toJson());
      expect(copy.coordinates, library);
      expect(copy, event);
    });

    test('events saved without a pin load with no coordinates', () {
      final json = event.toJson()
        ..remove('latitude')
        ..remove('longitude');
      expect(CampusEvent.fromJson(json).coordinates, isNull);
    });

    test('clearCoordinates removes the pin but keeps the name', () {
      final unpinned = event.copyWith(clearCoordinates: true);
      expect(unpinned.coordinates, isNull);
      expect(unpinned.location, 'Library, Room 3');
    });

    test('a pin without a name is labelled "Pinned location"', () {
      final pinOnly = event.copyWith(location: '');
      expect(pinOnly.hasLocation, isTrue);
      expect(pinOnly.locationLabel, 'Pinned location');
      expect(event.locationLabel, 'Library, Room 3');
    });

    test('impossible coordinates are rejected', () {
      expect(
        () => CampusEvent.create(
          title: 'Nowhere',
          start: start,
          category: EventCategory.personal,
          coordinates: const GeoPoint(123, 0),
        ),
        throwsArgumentError,
      );
    });
  });
}
