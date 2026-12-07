import 'dart:io';

import 'package:campus_event_planner/models/event.dart';
import 'package:campus_event_planner/models/geo_point.dart';
import 'package:campus_event_planner/services/sqflite_event_repository.dart';
import 'package:campus_event_planner/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// These tests run SQLite on the computer (via sqflite_common_ffi) with a
/// fresh in-memory database for each test, so nothing touches a phone.
void main() {
  late SqfliteEventRepository repository;

  setUpAll(sqfliteFfiInit);

  SqfliteEventRepository createRepository({EventRepository? migrateFrom}) =>
      SqfliteEventRepository(
        dbFactory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
        migrateFrom: migrateFrom,
      );

  tearDown(() => repository.close());

  final start = DateTime(2026, 9, 15, 10);

  test('a new database starts empty', () async {
    repository = createRepository();
    expect(await repository.loadEvents(), isEmpty);
  });

  test('saved events load back exactly, sorted by start time', () async {
    repository = createRepository();
    final later = CampusEvent.create(
      title: 'Hackathon',
      start: start.add(const Duration(days: 1)),
      end: start.add(const Duration(days: 1, hours: 3)),
      category: EventCategory.campus,
      location: 'Student Union',
      coordinates: const GeoPoint(39.0301, -84.4637),
      description: 'Bring a laptop',
    ).copyWith(isCompleted: true, changedByUser: true);
    final sooner = CampusEvent.create(
      title: 'Database Class',
      start: start,
      category: EventCategory.classSession,
    );

    await repository.saveEvents([later, sooner]);

    expect(await repository.loadEvents(), [sooner, later]);
  });

  test('saving replaces what was there before', () async {
    repository = createRepository();
    final a = CampusEvent.create(
        title: 'A', start: start, category: EventCategory.personal);
    final b = CampusEvent.create(
        title: 'B', start: start, category: EventCategory.personal);

    await repository.saveEvents([a, b]);
    await repository.saveEvents([b]);

    expect(await repository.loadEvents(), [b]);
  });

  test('events from the old storage are copied over once', () async {
    final oldEvent = CampusEvent.create(
        title: 'Old club meeting', start: start, category: EventCategory.club);
    final oldStorage = InMemoryEventRepository([oldEvent]);
    repository = createRepository(migrateFrom: oldStorage);

    expect(await repository.loadEvents(), [oldEvent]);
    expect(await oldStorage.loadEvents(), isEmpty);

    // Deleting everything must not bring the old events back.
    await repository.saveEvents([]);
    expect(await repository.loadEvents(), isEmpty);
  });

  test('a version 1 database is upgraded without losing events', () async {
    final dir = await Directory.systemTemp.createTemp('campus_events_test');
    final path = '${dir.path}/events.db';

    // Build the database exactly as the first sqflite version of the app did.
    final oldDb = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) => db.execute('''
          CREATE TABLE events (
            id TEXT PRIMARY KEY, title TEXT NOT NULL, start TEXT NOT NULL,
            end_time TEXT, category TEXT NOT NULL,
            location TEXT NOT NULL DEFAULT '',
            description TEXT NOT NULL DEFAULT '',
            is_completed INTEGER NOT NULL DEFAULT 0
          )
        '''),
      ),
    );
    await oldDb.insert('events', {
      'id': 'old-1',
      'title': 'Old lecture',
      'start': start.toIso8601String(),
      'category': 'classSession',
    });
    await oldDb.close();

    // tearDown closes `repository`; this test closes its own one below,
    // before deleting the file.
    repository = createRepository();
    final upgraded =
        SqfliteEventRepository(dbFactory: databaseFactoryFfi, path: path);
    final events = await upgraded.loadEvents();

    expect(events.single.title, 'Old lecture');
    expect(events.single.changedByUser, isFalse);
    expect(events.single.coordinates, isNull);
    await upgraded.close();
    await dir.delete(recursive: true);
  });
}
