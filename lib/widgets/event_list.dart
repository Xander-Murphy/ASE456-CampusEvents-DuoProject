import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/event.dart';
import '../providers/event_providers.dart';
import '../screens/event_form_screen.dart';
import 'event_card.dart';

/// A scrollable list of [EventCard]s wired up to the [EventProvider]:
/// tap to edit, check to complete, swipe to delete (with Undo).
///
/// Home, Calendar and Events all reuse this instead of repeating the same
/// wiring three times (Composition over duplication).
class EventList extends StatelessWidget {
  const EventList({
    super.key,
    required this.events,
    required this.emptyState,
    this.header,
    this.shrinkWrap = false,
  });

  final List<CampusEvent> events;
  final Widget emptyState;
  final Widget? header;
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return ListView(
        shrinkWrap: shrinkWrap,
        children: [if (header != null) header!, emptyState],
      );
    }

    final hasHeader = header != null;
    return ListView.builder(
      shrinkWrap: shrinkWrap,
      padding: const EdgeInsets.only(bottom: 96), // keep clear of the + button
      itemCount: events.length + (hasHeader ? 1 : 0),
      itemBuilder: (context, index) {
        if (hasHeader && index == 0) return header!;
        final event = events[index - (hasHeader ? 1 : 0)];
        return EventCard(
          key: ValueKey(event.id),
          event: event,
          onTap: () => EventFormScreen.open(context, event: event),
          onToggleCompleted: () =>
              context.read<EventProvider>().toggleCompleted(event.id),
          onDelete: () => _deleteWithUndo(context, event),
        );
      },
    );
  }

  static void _deleteWithUndo(BuildContext context, CampusEvent event) {
    final provider = context.read<EventProvider>();
    final messenger = ScaffoldMessenger.of(context);
    provider.deleteEvent(event.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted "${event.title}"'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => provider.restoreEvent(event),
          ),
        ),
      );
  }
}

/// Friendly placeholder shown when a list has nothing in it.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
  });

  final IconData icon;
  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
      child: Column(
        children: [
          Icon(icon, size: 56, color: muted.withValues(alpha: 0.6)),
          const SizedBox(height: 16),
          Text(title, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(
              message!,
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
