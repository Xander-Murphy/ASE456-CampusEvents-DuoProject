import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/event.dart';
import '../models/event_filter.dart';
import '../providers/event_providers.dart';
import '../widgets/event_card.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  String search = '';
  EventCategory? selectedCategory; // null means "All"
  CompletionStatus status = CompletionStatus.upcoming;

  /// Builds one combined filter from the current choices.
  /// The screen decides *what* to filter by; the filter classes decide *how*.
  EventFilter get filter => AllOfFilter([
        SearchFilter(search),
        CategoryFilter({if (selectedCategory != null) selectedCategory!}),
        CompletionFilter(status),
      ]);

  @override
  Widget build(BuildContext context) {
    final results = context.watch<EventProvider>().filtered(filter);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: TextField(
            decoration: const InputDecoration(labelText: 'Search'),
            onChanged: (value) {
              setState(() {
                search = value;
              });
            },
          ),
        ),
        Row(
          children: [
            const SizedBox(width: 8),
            DropdownButton<EventCategory?>(
              value: selectedCategory,
              items: [
                const DropdownMenuItem(value: null, child: Text('All')),
                for (var c in EventCategory.values)
                  DropdownMenuItem(value: c, child: Text(c.label)),
              ],
              onChanged: (value) {
                setState(() {
                  selectedCategory = value;
                });
              },
            ),
            const Spacer(),
            DropdownButton<CompletionStatus>(
              value: status,
              items: const [
                DropdownMenuItem(value: CompletionStatus.upcoming, child: Text('Upcoming')),
                DropdownMenuItem(value: CompletionStatus.completed, child: Text('Completed')),
                DropdownMenuItem(value: CompletionStatus.all, child: Text('All')),
              ],
              onChanged: (value) {
                setState(() {
                  status = value!;
                });
              },
            ),
            const SizedBox(width: 8),
          ],
        ),
        if (results.isEmpty) const Text('No events found.'),
        Expanded(
          child: ListView(
            children: [
              for (var e in results) EventCard(key: ValueKey(e.id), event: e),
            ],
          ),
        ),
      ],
    );
  }
}
