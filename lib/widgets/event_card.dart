import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/event.dart';
import '../providers/event_providers.dart';
import '../screens/events_screen.dart';
import '../utils/date_formatting.dart';
import 'category_chip.dart';

class EventCard extends StatelessWidget {
  final CampusEvent event;

  const EventCard({super.key, required this.event});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<EventProvider>();

    String subtitle = formatDate(event.start);
    if (event.hasLocation) {
      subtitle = '$subtitle\n${event.location}';
    }

    return Card(
      child: ListTile(
        leading: Checkbox(
          value: event.isCompleted,
          onChanged: (_) => provider.toggleCompleted(event.id),
        ),
        title: Text(event.title),
        subtitle: Text(subtitle),
        isThreeLine: event.hasLocation,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CategoryChip(category: event.category),
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () => provider.deleteEvent(event.id),
            ),
          ],
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => AddEventScreen(event: event)),
          );
        },
      ),
    );
  }
}
