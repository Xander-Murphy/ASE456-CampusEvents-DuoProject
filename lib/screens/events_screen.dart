import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/event.dart';
import '../models/event_filter.dart';
import '../providers/event_providers.dart';
import '../utils/date_formatting.dart';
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

// Used for both adding a new event and editing an existing one.
class AddEventScreen extends StatefulWidget {
  final CampusEvent? event;

  const AddEventScreen({super.key, this.event});

  @override
  State<AddEventScreen> createState() => _AddEventScreenState();
}

class _AddEventScreenState extends State<AddEventScreen> {
  TextEditingController titleController = TextEditingController();
  TextEditingController locationController = TextEditingController();
  TextEditingController descriptionController = TextEditingController();
  EventCategory category = EventCategory.classSession;
  DateTime date = DateTime.now().add(const Duration(hours: 1));

  @override
  void initState() {
    super.initState();
    if (widget.event != null) {
      titleController.text = widget.event!.title;
      locationController.text = widget.event!.location;
      descriptionController.text = widget.event!.description;
      category = widget.event!.category;
      date = widget.event!.start;
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    locationController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  Future<void> pickDate() async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        date = DateTime(picked.year, picked.month, picked.day, date.hour, date.minute);
      });
    }
  }

  Future<void> pickTime() async {
    TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(date),
    );
    if (picked != null) {
      setState(() {
        date = DateTime(date.year, date.month, date.day, picked.hour, picked.minute);
      });
    }
  }

  Future<void> save() async {
    final provider = context.read<EventProvider>();
    try {
      if (widget.event == null) {
        await provider.addEvent(CampusEvent.create(
          title: titleController.text,
          start: date,
          category: category,
          location: locationController.text,
          description: descriptionController.text,
        ));
      } else {
        await provider.updateEvent(widget.event!.copyWith(
          title: titleController.text.trim(),
          start: date,
          category: category,
          location: locationController.text.trim(),
          description: descriptionController.text.trim(),
        ));
      }
    } on ArgumentError catch (e) {
      // The model rejects invalid events, e.g. a blank title.
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${e.message}')),
      );
      return;
    }

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.event == null ? 'New Event' : 'Edit Event'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: titleController,
            decoration: const InputDecoration(labelText: 'Title'),
          ),
          const SizedBox(height: 16),
          DropdownButton<EventCategory>(
            value: category,
            isExpanded: true,
            items: [
              for (var c in EventCategory.values)
                DropdownMenuItem(value: c, child: Text(c.label)),
            ],
            onChanged: (value) {
              setState(() {
                category = value!;
              });
            },
          ),
          const SizedBox(height: 16),
          Text('When: ${formatDate(date)}'),
          Row(
            children: [
              TextButton(onPressed: pickDate, child: const Text('Pick date')),
              TextButton(onPressed: pickTime, child: const Text('Pick time')),
            ],
          ),
          TextField(
            controller: locationController,
            decoration: const InputDecoration(labelText: 'Location'),
          ),
          TextField(
            controller: descriptionController,
            decoration: const InputDecoration(labelText: 'Description'),
            maxLines: 3,
          ),
          const SizedBox(height: 24),
          ElevatedButton(onPressed: save, child: const Text('Save')),
        ],
      ),
    );
  }
}
