import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../models/event.dart';
import '../providers/event_providers.dart';
import '../utils/date_formatting.dart';
import '../widgets/event_list.dart';
import 'event_form_screen.dart';

/// Month/2-week/week calendar with colored dots for each day's events,
/// and the selected day's events listed underneath.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  CalendarFormat _format = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EventProvider>();
    final scheme = Theme.of(context).colorScheme;
    final selectedEvents = provider.eventsOn(_selectedDay);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendar'),
        actions: [
          TextButton(
            onPressed: () => setState(() {
              _focusedDay = DateTime.now();
              _selectedDay = DateTime.now();
            }),
            child: const Text('Today'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        // Its own hero tag: the Home tab's + button stays alive in the
        // background, and two buttons sharing the default tag crash
        // Flutter's page transition in debug mode.
        heroTag: 'calendar-add-event',
        tooltip: 'Add event on this day',
        onPressed: () => EventFormScreen.open(context, initialDate: _selectedDay),
        child: const Icon(Icons.add),
      ),
      // The calendar scrolls together with the day's events, so it still
      // fits when the phone is turned sideways.
      body: EventList(
        events: selectedEvents,
        header: Column(
          children: [
            TableCalendar<CampusEvent>(
              firstDay: DateTime(2020),
              lastDay: DateTime(2100),
              focusedDay: _focusedDay,
              calendarFormat: _format,
              startingDayOfWeek: StartingDayOfWeek.sunday,
              // Only horizontal swipes (change month), so vertical drags
              // scroll the page instead of changing the calendar format.
              availableGestures: AvailableGestures.horizontalSwipe,
              availableCalendarFormats: const {
                CalendarFormat.month: 'Month',
                CalendarFormat.twoWeeks: '2 weeks',
                CalendarFormat.week: 'Week',
              },
              selectedDayPredicate: (day) => isSameDay(day, _selectedDay),
              eventLoader: provider.eventsOn,
              onDaySelected: (selected, focused) => setState(() {
                _selectedDay = selected;
                _focusedDay = focused;
              }),
              onFormatChanged: (format) => setState(() => _format = format),
              onPageChanged: (focused) => _focusedDay = focused,
              headerStyle: const HeaderStyle(titleCentered: true),
              calendarStyle: CalendarStyle(
                outsideDaysVisible: false,
                todayDecoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.25),
                  shape: BoxShape.circle,
                ),
                todayTextStyle: TextStyle(color: scheme.onSurface),
                selectedDecoration:
                    BoxDecoration(color: scheme.primary, shape: BoxShape.circle),
                selectedTextStyle: TextStyle(color: scheme.onPrimary),
              ),
              calendarBuilders: CalendarBuilders(
                markerBuilder: (context, day, events) =>
                    events.isEmpty ? null : _DayMarkers(events: events),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  DateFormatting.relativeDay(_selectedDay),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
          ],
        ),
        emptyState: const EmptyState(
          icon: Icons.free_breakfast_outlined,
          title: 'Nothing planned',
          message: 'Tap + to add something to this day.',
        ),
      ),
    );
  }
}

/// Up to three small dots in each event's category color.
class _DayMarkers extends StatelessWidget {
  const _DayMarkers({required this.events});

  static const int _maxDots = 3;
  final List<CampusEvent> events;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 4,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final event in events.take(_maxDots))
            Container(
              width: 6,
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 1),
              decoration: BoxDecoration(
                color: event.isCompleted
                    ? event.category.color.withValues(alpha: 0.35)
                    : event.category.color,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}
