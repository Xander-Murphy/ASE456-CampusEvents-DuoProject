import 'package:campus_event_planner/models/event.dart';
import 'package:campus_event_planner/providers/event_providers.dart';
import 'package:campus_event_planner/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';

CampusEvent _event(String title, DateTime start,
        [EventCategory category = EventCategory.personal]) =>
    CampusEvent.create(title: title, start: start, category: category);

void main() {
  late InMemoryEventRepository repository;
  late EventProvider provider;

  setUp(() async {
    repository = InMemoryEventRepository();
    provider = EventProvider(repository);
    await provider.load();
  });

  test('addEvent keeps events sorted by start time and saves them', () async {
    final later = _event('Later', DateTime(2026, 9, 20));
    final sooner = _event('Sooner', DateTime(2026, 9, 18));

    await provider.addEvent(later);
    await provider.addEvent(sooner);

    expect(provider.events, [sooner, later]);
    expect(await repository.loadEvents(), [sooner, later]);
  });

  test('updateEvent replaces the matching event', () async {
    final event = _event('Quiz', DateTime(2026, 9, 18));
    await provider.addEvent(event);

    await provider.updateEvent(event.copyWith(title: 'Quiz 2'));

    expect(provider.events.single.title, 'Quiz 2');
  });

  test('updateEvent throws for an unknown id', () {
    expect(
      () => provider.updateEvent(_event('Ghost', DateTime(2026, 9, 18))),
      throwsStateError,
    );
  });

  test('deleteEvent and restoreEvent support undo', () async {
    final event = _event('Lab', DateTime(2026, 9, 18));
    await provider.addEvent(event);

    await provider.deleteEvent(event.id);
    expect(provider.events, isEmpty);

    await provider.restoreEvent(event);
    expect(provider.events, [event]);
  });

  test('toggleCompleted flips the flag', () async {
    final event = _event('Reading', DateTime(2026, 9, 18));
    await provider.addEvent(event);

    await provider.toggleCompleted(event.id);
    expect(provider.findById(event.id)!.isCompleted, isTrue);

    await provider.toggleCompleted(event.id);
    expect(provider.findById(event.id)!.isCompleted, isFalse);
  });

  test('clearCompleted removes only completed events', () async {
    final keep = _event('Keep', DateTime(2026, 9, 18));
    final done = _event('Done', DateTime(2026, 9, 19));
    await provider.addEvent(keep);
    await provider.addEvent(done);
    await provider.toggleCompleted(done.id);

    final removed = await provider.clearCompleted();

    expect(removed, 1);
    expect(provider.events, [keep]);
  });

  test('upcoming and eventsOn query the current list', () async {
    final now = DateTime(2026, 9, 15, 12);
    final past = _event('Past', DateTime(2026, 9, 14));
    final future = _event('Future', DateTime(2026, 9, 16, 9));
    await provider.addEvent(past);
    await provider.addEvent(future);

    expect(provider.upcoming(now: now), [future]);
    expect(provider.eventsOn(DateTime(2026, 9, 16)), [future]);
  });

  test('load reads previously saved events', () async {
    final saved = _event('Saved', DateTime(2026, 9, 18));
    final fresh = EventProvider(InMemoryEventRepository([saved]));

    await fresh.load();

    expect(fresh.events, [saved]);
    expect(fresh.isLoading, isFalse);
  });

  test('the events list cannot be modified from outside', () {
    expect(
      () => provider.events.add(_event('Sneaky', DateTime(2026, 9, 18))),
      throwsUnsupportedError,
    );
  });

  group('auto-complete', () {
    final start = DateTime(2026, 9, 15, 10);
    final twoHoursLater = start.add(const Duration(hours: 2));

    test('marks finished classes and campus events completed and saves',
        () async {
      final lecture = _event('Lecture', start, EventCategory.classSession);
      final essay = _event('Essay due', start, EventCategory.assignment);
      await provider.addEvent(lecture);
      await provider.addEvent(essay);

      final changed = await provider.autoCompletePastEvents(now: twoHoursLater);

      expect(changed, 1);
      expect(provider.findById(lecture.id)!.isCompleted, isTrue);
      expect(provider.findById(essay.id)!.isCompleted, isFalse);
      final saved = await repository.loadEvents();
      expect(saved.firstWhere((e) => e.id == lecture.id).isCompleted, isTrue);
    });

    test('does not re-complete an event the student unticked', () async {
      final talk = _event('Guest talk', start, EventCategory.campus);
      await provider.addEvent(talk);
      await provider.autoCompletePastEvents(now: twoHoursLater);

      await provider.toggleCompleted(talk.id); // student unticks it
      final changed = await provider.autoCompletePastEvents(
          now: twoHoursLater.add(const Duration(days: 1)));

      expect(changed, 0);
      expect(provider.findById(talk.id)!.isCompleted, isFalse);
    });

    test('load completes events that finished while the app was closed',
        () async {
      final club = _event('Club', start, EventCategory.club);
      final fresh = EventProvider(
        InMemoryEventRepository([club]),
        clock: () => twoHoursLater,
      );

      await fresh.load();

      expect(fresh.findById(club.id)!.isCompleted, isTrue);
    });
  });
}
