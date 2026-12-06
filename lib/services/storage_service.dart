import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/event.dart';

/// Where events are saved and loaded from.
///
/// The rest of the app depends on this abstraction, not on a concrete
/// storage library (Dependency Inversion). Swapping SharedPreferences for
/// SQLite, Hive, or a cloud backend later means writing one new class that
/// implements this interface — nothing else changes.
abstract interface class EventRepository {
  Future<List<CampusEvent>> loadEvents();
  Future<void> saveEvents(List<CampusEvent> events);
}

/// Persists events on the device as a JSON list in SharedPreferences.
///
/// Uses the same storage key as the earlier version of the app, so events
/// a student already saved are still there after updating.
class SharedPreferencesEventRepository implements EventRepository {
  static const String _storageKey = 'events';

  @override
  Future<List<CampusEvent>> loadEvents() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => CampusEvent.fromJson(e as Map<String, dynamic>))
          .toList();
    } on FormatException {
      // Corrupted data shouldn't brick the app; start fresh instead.
      return [];
    } on TypeError {
      return [];
    }
  }

  @override
  Future<void> saveEvents(List<CampusEvent> events) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(events.map((e) => e.toJson()).toList());
    await prefs.setString(_storageKey, raw);
  }
}

/// Keeps events in memory only. Used by tests (and handy for demos),
/// since it needs no device plugins.
class InMemoryEventRepository implements EventRepository {
  InMemoryEventRepository([List<CampusEvent> seed = const []])
      : _events = List.of(seed);

  List<CampusEvent> _events;

  @override
  Future<List<CampusEvent>> loadEvents() async => List.of(_events);

  @override
  Future<void> saveEvents(List<CampusEvent> events) async {
    _events = List.of(events);
  }
}
