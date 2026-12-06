import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/event_providers.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EventProvider>();

    return ListView(
      children: [
        ListTile(
          title: const Text('Saved events'),
          trailing: Text('${provider.events.length}'),
        ),
        ListTile(
          title: const Text('Delete completed events'),
          subtitle: Text('${provider.completedCount} completed'),
          onTap: provider.clearCompleted,
        ),
        ListTile(
          title: const Text('Delete all events'),
          onTap: provider.clearAll,
        ),
        const ListTile(
          title: Text('Campus Event Planner'),
          subtitle: Text('Xander Murphy & Joseph Gallucci'),
        ),
      ],
    );
  }
}
