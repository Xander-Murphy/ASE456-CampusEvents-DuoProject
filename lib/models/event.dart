import 'package:flutter/material.dart';

import 'geo_point.dart';

/// The kinds of things a student can put on their planner.
///
/// An enhanced enum keeps each category's display data (label, icon, color)
/// next to the value itself, so the UI never needs a `switch` to look them up
/// (Open/Closed: adding a category is a one-line change here).
enum EventCategory {
  // The last value says whether events of this kind are marked completed
  // automatically once they're over (see CampusEvent.shouldAutoComplete).
  // Things you attend finish by themselves; an assignment being past due
  // doesn't mean it's done.
  classSession('Class', Icons.school_outlined, Color(0xFF3F6FD8), true),
  assignment('Assignment', Icons.assignment_outlined, Color(0xFFD9822B), false),
  club('Club', Icons.groups_outlined, Color(0xFF2E9E6A), true),
  campus('Campus Event', Icons.celebration_outlined, Color(0xFF9C4DCC), true),
  personal('Personal', Icons.person_outline, Color(0xFFD64566), false);

  const EventCategory(this.label, this.icon, this.color, this.autoCompletes);

  final String label;
  final IconData icon;
  final Color color;
  final bool autoCompletes;

  /// Looks up a category by its stored name, or by its label (events saved
  /// before this version stored labels such as "Club"). Falls back to
  /// [personal] so old or corrupted data never crashes the app.
  static EventCategory fromName(String? name) => EventCategory.values.firstWhere(
        (c) => c.name == name || c.label == name,
        orElse: () => EventCategory.personal,
      );
}

/// A single item on the planner.
///
/// Immutable by design (Encapsulation): every field is `final`, and changes
/// are made by producing a new copy with [copyWith]. That keeps state changes
/// predictable and makes the class safe to share between widgets.
@immutable
class CampusEvent {
  const CampusEvent({
    required this.id,
    required this.title,
    required this.start,
    required this.category,
    this.end,
    this.location = '',
    this.coordinates,
    this.description = '',
    this.isCompleted = false,
    this.changedByUser = false,
  });

  /// How long after an event ends before it's marked completed automatically.
  static const Duration autoCompleteDelay = Duration(hours: 1);

  /// Creates a brand-new event with a generated id and validated fields.
  ///
  /// Throws [ArgumentError] when the title is blank or the end time is
  /// before the start time, so invalid events can never enter the app.
  factory CampusEvent.create({
    required String title,
    required DateTime start,
    required EventCategory category,
    DateTime? end,
    String location = '',
    GeoPoint? coordinates,
    String description = '',
  }) {
    final event = CampusEvent(
      id: generateId(),
      title: title.trim(),
      start: start,
      end: end,
      category: category,
      location: location.trim(),
      coordinates: coordinates,
      description: description.trim(),
    );
    event.validate();
    return event;
  }

  final String id;
  final String title;
  final DateTime start;
  final DateTime? end;
  final EventCategory category;
  /// The place's name as the student wrote it, e.g. "Engineering 204".
  final String location;

  /// Where the place is on the map, if the student pinned it.
  final GeoPoint? coordinates;
  final String description;
  final bool isCompleted;

  /// True once the student has ticked or unticked this event by hand.
  /// From then on the app never changes its completed state by itself.
  final bool changedByUser;

  bool get hasLocation => location.isNotEmpty || coordinates != null;

  /// What to show for the location: its name, or "Pinned location" when
  /// only a map pin was set.
  String get locationLabel => location.isNotEmpty
      ? location
      : (coordinates != null ? 'Pinned location' : '');
  bool get hasDescription => description.isNotEmpty;

  /// True when the event starts on the same calendar day as [day].
  bool occursOn(DateTime day) =>
      start.year == day.year && start.month == day.month && start.day == day.day;

  /// True when the event hasn't been completed and hasn't already finished.
  bool isUpcoming(DateTime now) => !isCompleted && (end ?? start).isAfter(now);

  /// True when the app should mark this event completed on its own:
  /// it's a kind of event that finishes by itself (a class, club meeting or
  /// campus event), it ended more than [autoCompleteDelay] ago, it isn't
  /// completed yet, and the student hasn't changed it by hand.
  /// Without an end time, the start time counts as the end.
  bool shouldAutoComplete(DateTime now) =>
      !isCompleted &&
      !changedByUser &&
      category.autoCompletes &&
      now.isAfter((end ?? start).add(autoCompleteDelay));

  /// Throws [ArgumentError] if this event's data is invalid.
  void validate() {
    if (title.trim().isEmpty) {
      throw ArgumentError.value(title, 'title', 'Title cannot be empty');
    }
    if (end != null && end!.isBefore(start)) {
      throw ArgumentError.value(end, 'end', 'End time must be after start time');
    }
    if (coordinates != null && !coordinates!.isValid) {
      throw ArgumentError.value(
          coordinates, 'coordinates', 'That map location is not valid');
    }
  }

  CampusEvent copyWith({
    String? title,
    DateTime? start,
    DateTime? end,
    bool clearEnd = false,
    EventCategory? category,
    String? location,
    GeoPoint? coordinates,
    bool clearCoordinates = false,
    String? description,
    bool? isCompleted,
    bool? changedByUser,
  }) {
    return CampusEvent(
      id: id,
      title: title ?? this.title,
      start: start ?? this.start,
      end: clearEnd ? null : (end ?? this.end),
      category: category ?? this.category,
      location: location ?? this.location,
      coordinates: clearCoordinates ? null : (coordinates ?? this.coordinates),
      description: description ?? this.description,
      isCompleted: isCompleted ?? this.isCompleted,
      changedByUser: changedByUser ?? this.changedByUser,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'start': start.toIso8601String(),
        'end': end?.toIso8601String(),
        'category': category.name,
        'location': location,
        'latitude': coordinates?.latitude,
        'longitude': coordinates?.longitude,
        'description': description,
        'isCompleted': isCompleted,
        'changedByUser': changedByUser,
      };

  /// Reads an event saved by [toJson].
  ///
  /// Also accepts the older format ('date', 'completed', no 'id'), so events
  /// saved before this version still load after updating the app.
  factory CampusEvent.fromJson(Map<String, dynamic> json) {
    final endRaw = json['end'] as String?;
    return CampusEvent(
      id: json['id'] as String? ?? generateId(),
      title: json['title'] as String? ?? '',
      start: DateTime.parse((json['start'] ?? json['date']) as String),
      end: endRaw == null ? null : DateTime.parse(endRaw),
      category: EventCategory.fromName(json['category'] as String?),
      location: json['location'] as String? ?? '',
      coordinates: _readCoordinates(json['latitude'], json['longitude']),
      description: json['description'] as String? ?? '',
      isCompleted:
          (json['isCompleted'] ?? json['completed']) as bool? ?? false,
      changedByUser: json['changedByUser'] as bool? ?? false,
    );
  }

  /// Saved coordinates are two numbers; events without a pin have neither.
  static GeoPoint? _readCoordinates(Object? latitude, Object? longitude) {
    if (latitude is num && longitude is num) {
      return GeoPoint(latitude.toDouble(), longitude.toDouble());
    }
    return null;
  }

  static int _idCounter = 0;

  /// A unique id built from the current time plus a counter, so two events
  /// created in the same microsecond still get different ids.
  static String generateId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${_idCounter++}';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CampusEvent &&
          other.id == id &&
          other.title == title &&
          other.start == start &&
          other.end == end &&
          other.category == category &&
          other.location == location &&
          other.coordinates == coordinates &&
          other.description == description &&
          other.isCompleted == isCompleted &&
          other.changedByUser == changedByUser;

  @override
  int get hashCode => Object.hash(id, title, start, end, category, location,
      coordinates, description, isCompleted, changedByUser);

  @override
  String toString() => 'CampusEvent($id, "$title", ${category.label}, $start)';
}
