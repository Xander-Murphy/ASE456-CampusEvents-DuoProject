import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/event.dart';
import '../models/event_filter.dart';
import '../providers/event_providers.dart';
import '../widgets/category_chip.dart';
import '../widgets/event_list.dart';

/// Every event, with search, category filters and an
/// All / Upcoming / Completed switch.
class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  final _searchController = TextEditingController();
  final Set<EventCategory> _categories = {};
  CompletionStatus _status = CompletionStatus.upcoming;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Builds one combined filter from the current UI choices.
  /// The screen decides *what* to filter by; the filter classes decide *how*.
  EventFilter get _filter => AllOfFilter([
        SearchFilter(_searchController.text),
        CategoryFilter(_categories),
        CompletionFilter(_status),
      ]);

  bool get _hasActiveFilters =>
      _searchController.text.isNotEmpty || _categories.isNotEmpty;

  void _toggleCategory(EventCategory category, bool selected) {
    setState(() {
      selected ? _categories.add(category) : _categories.remove(category);
    });
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _categories.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EventProvider>();
    final results = provider.filtered(_filter);

    return Scaffold(
      appBar: AppBar(title: const Text('Events')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SearchBar(
              controller: _searchController,
              hintText: 'Search title, location, notes…',
              leading: const Icon(Icons.search),
              elevation: const WidgetStatePropertyAll(0.0),
              trailing: [
                if (_searchController.text.isNotEmpty)
                  IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(_searchController.clear),
                  ),
              ],
              onChanged: (_) => setState(() {}),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final category in EventCategory.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: CategoryChip.selectable(
                      category,
                      selected: _categories.contains(category),
                      onSelected: (selected) => _toggleCategory(category, selected),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<CompletionStatus>(
                segments: const [
                  ButtonSegment(value: CompletionStatus.upcoming, label: Text('Upcoming')),
                  ButtonSegment(value: CompletionStatus.completed, label: Text('Completed')),
                  ButtonSegment(value: CompletionStatus.all, label: Text('All')),
                ],
                selected: {_status},
                showSelectedIcon: false,
                onSelectionChanged: (s) => setState(() => _status = s.first),
              ),
            ),
          ),
          Expanded(
            child: EventList(
              events: results,
              emptyState: _hasActiveFilters
                  ? Column(
                      children: [
                        const EmptyState(
                          icon: Icons.search_off,
                          title: 'No matching events',
                          message: 'Try a different search or category.',
                        ),
                        TextButton(
                          onPressed: _clearFilters,
                          child: const Text('Clear filters'),
                        ),
                      ],
                    )
                  : EmptyState(
                      icon: Icons.event_note_outlined,
                      title: switch (_status) {
                        CompletionStatus.completed => 'No completed events yet',
                        _ => 'No events yet',
                      },
                      message: 'Tap + to create one.',
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
