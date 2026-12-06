import 'package:flutter/material.dart';

/// The kinds of things a student can put on their planner.
///
/// An enhanced enum keeps each category's display data (label, icon, color)
/// next to the value itself, so the UI never needs a `switch` to look them up
/// (Open/Closed: adding a category is a one-line change here).
enum EventCategory {
  classSession('Class', Icons.school_outlined, Color(0xFF3F6FD8)),
  assignment('Assignment', Icons.assignment_outlined, Color(0xFFD9822B)),
  club('Club', Icons.groups_outlined, Color(0xFF2E9E6A)),
  campus('Campus Event', Icons.celebration_outlined, Color(0xFF9C4DCC)),
  personal('Personal', Icons.person_outline, Color(0xFFD64566));

  const EventCategory(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;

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
    this.description = '',
    this.isCompleted = false,
  });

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
    String description = '',
  }) {
    final event = CampusEvent(
      id: generateId(),
      title: title.trim(),
      start: start,
      end: end,
      category: category,
      location: location.trim(),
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
  final String location;
  final String description;
  final bool isCompleted;

  bool get hasLocation => location.isNotEmpty;
  bool get hasDescription => description.isNotEmpty;

  /// True when the event starts on the same calendar day as [day].
  bool occursOn(DateTime day) =>
      start.year == day.year && start.month == day.month && start.day == day.day;

  /// True when the event hasn't been completed and hasn't already finished.
  bool isUpcoming(DateTime now) => !isCompleted && (end ?? start).isAfter(now);

  /// Throws [ArgumentError] if this event's data is invalid.
  void validate() {
    if (title.trim().isEmpty) {
      throw ArgumentError.value(title, 'title', 'Title cannot be empty');
    }
    if (end != null && end!.isBefore(start)) {
      throw ArgumentError.value(end, 'end', 'End time must be after start time');
    }
  }

  CampusEvent copyWith({
    String? title,
    DateTime? start,
    DateTime? end,
    bool clearEnd = false,
    EventCategory? category,
    String? location,
    String? description,
    bool? isCompleted,
  }) {
    return CampusEvent(
      id: id,
      title: title ?? this.title,
      start: start ?? this.start,
      end: clearEnd ? null : (end ?? this.end),
      category: category ?? this.category,
      location: location ?? this.location,
      description: description ?? this.description,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'start': start.toIso8601String(),
        'end': end?.toIso8601String(),
        'category': category.name,
        'location': location,
        'description': description,
        'isCompleted': isCompleted,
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
      description: json['description'] as String? ?? '',
      isCompleted:
          (json['isCompleted'] ?? json['completed']) as bool? ?? false,
    );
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
          other.description == description &&
          other.isCompleted == isCompleted;

  @override
  int get hashCode => Object.hash(
      id, title, start, end, category, location, description, isCompleted);

  @override
  String toString() => 'CampusEvent($id, "$title", ${category.label}, $start)';
}
