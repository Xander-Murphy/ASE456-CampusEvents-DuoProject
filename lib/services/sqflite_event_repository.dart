import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/event.dart';
import 'storage_service.dart';

/// Stores events in a local SQLite database (one row per event).
///
/// Implements the same [EventRepository] interface as the
/// SharedPreferences version, so the rest of the app doesn't know or care
/// which one it is using (Dependency Inversion / Liskov Substitution).
///
/// The database-specific details (table name, column names, converting rows
/// to events) stay inside this class (Encapsulation).
class SqfliteEventRepository implements EventRepository {
  /// [dbFactory] and [path] are only needed by tests, which run SQLite on
  /// the computer instead of a phone. [migrateFrom] is the old storage to
  /// copy events from the first time the database is opened.
  SqfliteEventRepository({
    DatabaseFactory? dbFactory,
    String? path,
    EventRepository? migrateFrom,
  })  : _dbFactory = dbFactory ?? databaseFactory,
        _path = path,
        _migrateFrom = migrateFrom;

  static const String _fileName = 'campus_events.db';
  /// Version history: 1 = first table; 2 = added changed_by_user;
  /// 3 = added latitude and longitude (map pins).
  static const int _version = 3;
  static const String _table = 'events';

  final DatabaseFactory _dbFactory;
  final String? _path;
  final EventRepository? _migrateFrom;

  /// Opened the first time it's needed, then reused.
  late final Future<Database> _database = _open();

  Future<Database> _open() async {
    final path = _path ?? join(await _dbFactory.getDatabasesPath(), _fileName);
    return _dbFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _version,
        onCreate: _createTables,
        onUpgrade: _upgradeTables,
      ),
    );
  }

  static Future<void> _createTables(Database db, int version) {
    // "end" is a reserved word in SQL, so that column is called end_time.
    return db.execute('''
      CREATE TABLE $_table (
        id           TEXT PRIMARY KEY,
        title        TEXT NOT NULL,
        start        TEXT NOT NULL,
        end_time     TEXT,
        category     TEXT NOT NULL,
        location     TEXT NOT NULL DEFAULT '',
        latitude     REAL,
        longitude    REAL,
        description  TEXT NOT NULL DEFAULT '',
        is_completed INTEGER NOT NULL DEFAULT 0,
        changed_by_user INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  /// Brings a database made by an older version of the app up to date,
  /// keeping every event already in it.
  static Future<void> _upgradeTables(
      Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE $_table '
          'ADD COLUMN changed_by_user INTEGER NOT NULL DEFAULT 0');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE $_table ADD COLUMN latitude REAL');
      await db.execute('ALTER TABLE $_table ADD COLUMN longitude REAL');
    }
  }

  @override
  Future<List<CampusEvent>> loadEvents() async {
    final db = await _database;
    final rows = await db.query(_table, orderBy: 'start');

    final oldStorage = _migrateFrom;
    if (rows.isEmpty && oldStorage != null) {
      return _importFrom(oldStorage);
    }
    return rows.map(_fromRow).toList();
  }

  /// Replaces everything in the table with [events], all in one
  /// transaction, so a failure halfway through can't lose data.
  @override
  Future<void> saveEvents(List<CampusEvent> events) async {
    final db = await _database;
    await db.transaction((txn) async {
      await txn.delete(_table);
      final batch = txn.batch();
      for (final event in events) {
        batch.insert(_table, _toRow(event));
      }
      await batch.commit(noResult: true);
    });
  }

  /// Closes the database. Used by tests; the app keeps it open.
  Future<void> close() async => (await _database).close();

  /// Copies events from the old storage into the database once, then
  /// empties the old storage so deleted events can't come back later.
  Future<List<CampusEvent>> _importFrom(EventRepository oldStorage) async {
    final oldEvents = await oldStorage.loadEvents();
    if (oldEvents.isNotEmpty) {
      await saveEvents(oldEvents);
      await oldStorage.saveEvents(const []);
    }
    return oldEvents;
  }

  // ---- Converting between events and table rows ----------------------------

  static Map<String, Object?> _toRow(CampusEvent event) => {
        'id': event.id,
        'title': event.title,
        'start': event.start.toIso8601String(),
        'end_time': event.end?.toIso8601String(),
        'category': event.category.name,
        'location': event.location,
        'latitude': event.coordinates?.latitude,
        'longitude': event.coordinates?.longitude,
        'description': event.description,
        'is_completed': event.isCompleted ? 1 : 0, // SQLite has no bool type
        'changed_by_user': event.changedByUser ? 1 : 0,
      };

  /// Reuses the model's own JSON reading, so the parsing rules (unknown
  /// categories, missing fields) live in one place.
  static CampusEvent _fromRow(Map<String, Object?> row) => CampusEvent.fromJson({
        'id': row['id'],
        'title': row['title'],
        'start': row['start'],
        'end': row['end_time'],
        'category': row['category'],
        'location': row['location'],
        'latitude': row['latitude'],
        'longitude': row['longitude'],
        'description': row['description'],
        'isCompleted': row['is_completed'] == 1,
        'changedByUser': row['changed_by_user'] == 1,
      });
}
