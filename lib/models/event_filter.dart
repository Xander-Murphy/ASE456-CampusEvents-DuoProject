import 'event.dart';

/// A rule that decides whether an event should be shown.
///
/// This is the core of search & filtering:
/// * Abstraction — screens only know "a filter", never how it works.
/// * Polymorphism — each subclass answers [matches] in its own way.
/// * Composition — [AllOfFilter] combines any number of filters into one.
/// * Open/Closed — new rules (e.g. "this week") are new classes, with no
///   changes to existing code.
abstract class EventFilter {
  const EventFilter();

  bool matches(CampusEvent event);

  /// Returns only the events in [events] that pass this filter.
  List<CampusEvent> apply(Iterable<CampusEvent> events) =>
      events.where(matches).toList();
}

/// Lets everything through. Useful as a "no filter" default.
class AcceptAllFilter extends EventFilter {
  const AcceptAllFilter();

  @override
  bool matches(CampusEvent event) => true;
}

/// Case-insensitive text search across title, location and description.
class SearchFilter extends EventFilter {
  SearchFilter(String query) : _query = query.trim().toLowerCase();

  final String _query;

  @override
  bool matches(CampusEvent event) {
    if (_query.isEmpty) return true;
    return event.title.toLowerCase().contains(_query) ||
        event.location.toLowerCase().contains(_query) ||
        event.description.toLowerCase().contains(_query);
  }
}

/// Keeps events whose category is in the given set.
/// An empty set means "any category".
class CategoryFilter extends EventFilter {
  CategoryFilter(Set<EventCategory> categories)
      : _categories = Set.unmodifiable(categories);

  final Set<EventCategory> _categories;

  @override
  bool matches(CampusEvent event) =>
      _categories.isEmpty || _categories.contains(event.category);
}

/// Which events to show based on whether they're done.
enum CompletionStatus { all, upcoming, completed }

class CompletionFilter extends EventFilter {
  const CompletionFilter(this.status, {this.now});

  final CompletionStatus status;

  /// Injected "current time" so the filter is easy to test.
  final DateTime? now;

  @override
  bool matches(CampusEvent event) => switch (status) {
        CompletionStatus.all => true,
        CompletionStatus.completed => event.isCompleted,
        CompletionStatus.upcoming => event.isUpcoming(now ?? DateTime.now()),
      };
}

/// Keeps events that start within [from] (inclusive) and [to] (exclusive).
class DateRangeFilter extends EventFilter {
  const DateRangeFilter({required this.from, required this.to});

  final DateTime from;
  final DateTime to;

  @override
  bool matches(CampusEvent event) =>
      !event.start.isBefore(from) && event.start.isBefore(to);
}

/// Passes only when every inner filter passes (logical AND).
class AllOfFilter extends EventFilter {
  AllOfFilter(List<EventFilter> filters) : _filters = List.unmodifiable(filters);

  final List<EventFilter> _filters;

  @override
  bool matches(CampusEvent event) => _filters.every((f) => f.matches(event));
}
