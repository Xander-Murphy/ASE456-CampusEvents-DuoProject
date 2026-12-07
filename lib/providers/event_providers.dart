import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../models/event.dart';
import '../models/event_filter.dart';
import '../services/storage_service.dart';

/// Holds the app's list of events and is the only place that changes it.
///
/// * Encapsulation — the list is private; the UI gets a read-only view and
///   must go through the methods below to make changes.
/// * Dependency Inversion — it receives an [EventRepository] instead of
///   creating its own storage, so tests can pass an in-memory one.
/// * Single Responsibility — it manages event state; saving is delegated to
///   the repository and filtering to [EventFilter] objects.
class EventProvider extends ChangeNotifier {
  /// [clock] supplies the current time. Tests pass a fixed time; the app
  /// uses the real clock.
  EventProvider(this._repository, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final EventRepository _repository;
  final DateTime Function() _clock;
  final List<CampusEvent> _events = [];
  Timer? _autoCompleteTimer;

  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// All events, sorted by start time. Read-only.
  UnmodifiableListView<CampusEvent> get events => UnmodifiableListView(_events);

  /// Events that are not completed and haven't ended yet, soonest first.
  List<CampusEvent> upcoming({DateTime? now}) =>
      CompletionFilter(CompletionStatus.upcoming, now: now).apply(_events);

  /// Events that start on the given calendar day.
  List<CampusEvent> eventsOn(DateTime day) =>
      _events.where((e) => e.occursOn(day)).toList();

  /// Events that pass any [EventFilter] — the screens build the filter,
  /// the provider just applies it.
  List<CampusEvent> filtered(EventFilter filter) => filter.apply(_events);

  int get completedCount => _events.where((e) => e.isCompleted).length;

  CampusEvent? findById(String id) {
    for (final event in _events) {
      if (event.id == id) return event;
    }
    return null;
  }

  // ---- Loading -------------------------------------------------------------

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final loaded = await _repository.loadEvents();
      _events
        ..clear()
        ..addAll(loaded);
      _sort();
      await autoCompletePastEvents();
    } catch (e) {
      _errorMessage = 'Could not load your events.';
      debugPrint('EventProvider.load failed: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ---- Create / update / delete --------------------------------------------

  Future<void> addEvent(CampusEvent event) async {
    event.validate();
    _events.add(event);
    await _commit();
  }

  Future<void> updateEvent(CampusEvent updated) async {
    updated.validate();
    final index = _events.indexWhere((e) => e.id == updated.id);
    if (index == -1) {
      throw StateError('No event with id ${updated.id}');
    }
    _events[index] = updated;
    await _commit();
  }

  Future<void> deleteEvent(String id) async {
    _events.removeWhere((e) => e.id == id);
    await _commit();
  }

  /// Re-inserts an event that was just deleted (for "Undo" snackbars).
  Future<void> restoreEvent(CampusEvent event) async {
    if (findById(event.id) != null) return;
    _events.add(event);
    await _commit();
  }

  /// Ticks or unticks an event by hand. Marks it [CampusEvent.changedByUser]
  /// so the app's auto-complete never overrides the student's choice.
  Future<void> toggleCompleted(String id) async {
    final event = findById(id);
    if (event == null) return;
    await updateEvent(event.copyWith(
      isCompleted: !event.isCompleted,
      changedByUser: true,
    ));
  }

  // ---- Auto-complete -------------------------------------------------------

  /// Marks every event that [CampusEvent.shouldAutoComplete] as completed,
  /// saves once if anything changed, and returns how many changed.
  Future<int> autoCompletePastEvents({DateTime? now}) async {
    final time = now ?? _clock();
    var changed = 0;
    for (var i = 0; i < _events.length; i++) {
      if (_events[i].shouldAutoComplete(time)) {
        _events[i] = _events[i].copyWith(isCompleted: true);
        changed++;
      }
    }
    if (changed > 0) await _commit();
    return changed;
  }

  /// Re-checks for finished events every [every] while the app is open.
  void startAutoCompleteTimer({Duration every = const Duration(minutes: 1)}) {
    _autoCompleteTimer?.cancel();
    _autoCompleteTimer =
        Timer.periodic(every, (_) => autoCompletePastEvents());
  }

  @override
  void dispose() {
    _autoCompleteTimer?.cancel();
    super.dispose();
  }

  Future<int> clearCompleted() async {
    final before = _events.length;
    _events.removeWhere((e) => e.isCompleted);
    final removed = before - _events.length;
    await _commit();
    return removed;
  }

  Future<void> clearAll() async {
    _events.clear();
    await _commit();
  }

  // ---- Internals -----------------------------------------------------------

  void _sort() => _events.sort((a, b) => a.start.compareTo(b.start));

  /// Sorts, tells listeners, then saves. The UI updates immediately even
  /// though saving finishes a moment later.
  Future<void> _commit() async {
    _sort();
    notifyListeners();
    try {
      await _repository.saveEvents(List.of(_events));
    } catch (e) {
      _errorMessage = 'Could not save your changes.';
      debugPrint('EventProvider save failed: $e');
      notifyListeners();
    }
  }
}
