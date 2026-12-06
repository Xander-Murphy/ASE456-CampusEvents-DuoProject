import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/event_providers.dart';
import '../widgets/event_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // watch: rebuild this screen whenever the event list changes.
    final provider = context.watch<EventProvider>();
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final upcoming = provider.upcoming();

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
              for (final e in upcoming) EventCard(key: ValueKey(e.id), event: e),
            ],
          ),
        ),
      ],
    );
  }
}
