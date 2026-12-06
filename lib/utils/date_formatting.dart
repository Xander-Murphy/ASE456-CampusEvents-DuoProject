/// Turns a date into text like "9/15/2026 10:00 AM".
///
/// Lives on its own (not with the event list) because it's about how
/// things look on screen, not about the app's data.
String formatDate(DateTime d) {
  String minute = d.minute < 10 ? '0${d.minute}' : '${d.minute}';
  int hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  String amPm = d.hour < 12 ? 'AM' : 'PM';
  return '${d.month}/${d.day}/${d.year} $hour:$minute $amPm';
}
