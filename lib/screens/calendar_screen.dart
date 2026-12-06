import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/event_providers.dart';
import '../widgets/event_card.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime selectedDay = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final dayEvents = context.watch<EventProvider>().eventsOn(selectedDay);

    return ListView(
      children: [
        CalendarDatePicker(
          initialDate: selectedDay,
          firstDate: DateTime(2020),
          lastDate: DateTime(2100),
          onDateChanged: (day) {
            setState(() {
              selectedDay = day;
            });
          },
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Events on ${selectedDay.month}/${selectedDay.day}/${selectedDay.year}',
            style: const TextStyle(fontSize: 18),
          ),
        ),
        if (dayEvents.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('No events on this day.'),
          ),
        for (final e in dayEvents) EventCard(key: ValueKey(e.id), event: e),
      ],
    );
  }
}
