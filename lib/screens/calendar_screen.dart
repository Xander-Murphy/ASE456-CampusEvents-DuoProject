import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/event_providers.dart';
import '../utils/date_formatting.dart';
import '../widgets/event_list.dart';
import 'event_form_screen.dart';

/// Month calendar with the selected day's events listed underneath.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _selectedDay = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final selectedEvents = context.watch<EventProvider>().eventsOn(_selectedDay);

    return Scaffold(
      appBar: AppBar(title: const Text('Calendar')),
      floatingActionButton: FloatingActionButton(
        // Its own hero tag: the Home tab's + button stays alive in the
        // background, and two buttons sharing the default tag crash
        // Flutter's page transition in debug mode.
        heroTag: 'calendar-add-event',
        tooltip: 'Add event on this day',
        onPressed: () => EventFormScreen.open(context, initialDate: _selectedDay),
        child: const Icon(Icons.add),
      ),
      body: EventList(
        events: selectedEvents,
        header: Column(
          children: [
            CalendarDatePicker(
              initialDate: _selectedDay,
              firstDate: DateTime(2020),
              lastDate: DateTime(2100),
              onDateChanged: (day) => setState(() => _selectedDay = day),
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
