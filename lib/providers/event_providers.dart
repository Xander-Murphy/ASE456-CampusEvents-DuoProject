import '../models/event.dart';

// Every screen reads and changes this list directly.
List<CampusEvent> events = [];

/// Replaces the event with the same id as [updated].
void replaceEvent(CampusEvent updated) {
  final index = events.indexWhere((e) => e.id == updated.id);
  if (index != -1) events[index] = updated;
}

String formatDate(DateTime d) {
  String minute = d.minute < 10 ? '0${d.minute}' : '${d.minute}';
  int hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  String amPm = d.hour < 12 ? 'AM' : 'PM';
  return '${d.month}/${d.day}/${d.year} $hour:$minute $amPm';
}
