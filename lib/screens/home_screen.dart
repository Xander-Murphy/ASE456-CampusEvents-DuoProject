import 'package:flutter/material.dart';

import '../models/event.dart';
import '../providers/event_providers.dart';
import '../widgets/event_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    DateTime now = DateTime.now();
    List<CampusEvent> upcoming = events.where((e) => e.isUpcoming(now)).toList();
    upcoming.sort((a, b) => a.start.compareTo(b.start));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text('Upcoming Events', style: TextStyle(fontSize: 20)),
        ),
        if (upcoming.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('No upcoming events. Tap + to add one.'),
          ),
        Expanded(
          child: ListView(
            children: [
              for (var e in upcoming)
                EventCard(event: e, onChanged: () => setState(() {})),
            ],
          ),
        ),
      ],
    );
  }
}
