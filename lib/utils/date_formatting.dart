import 'package:intl/intl.dart';

import '../models/event.dart';

/// Turns dates into the short strings shown on screen,
/// e.g. "Sep 15 • 10:00 AM". Kept separate from the model so the model
/// stays free of presentation details (Single Responsibility).
abstract final class DateFormatting {
  static final DateFormat _day = DateFormat('MMM d');
  static final DateFormat _longDay = DateFormat('EEEE, MMMM d');
  static final DateFormat _time = DateFormat.jm();

  static String day(DateTime date) => _day.format(date);
  static String longDay(DateTime date) => _longDay.format(date);
  static String time(DateTime date) => _time.format(date);

  /// "Sep 15 • 10:00 AM" or "Sep 15 • 10:00 AM – 11:15 AM".
  static String eventWhen(CampusEvent event) {
    final start = '${day(event.start)} • ${time(event.start)}';
    final end = event.end;
    if (end == null) return start;
    if (event.occursOn(end)) return '$start – ${time(end)}';
    return '$start – ${day(end)} ${time(end)}';
  }

  /// "Today", "Tomorrow", or a long date, for section headers.
  static String relativeDay(DateTime date, {DateTime? now}) {
    final today = _dateOnly(now ?? DateTime.now());
    final diff = _dateOnly(date).difference(today).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    return longDay(date);
  }

  // UTC avoids off-by-one errors when a daylight-saving change falls between dates.
  static DateTime _dateOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);
}
