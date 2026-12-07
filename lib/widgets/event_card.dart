import 'package:flutter/material.dart';

import '../models/event.dart';
import '../utils/date_formatting.dart';
import 'category_chip.dart';

/// One event in a list: title, time, location, category and a
/// "completed" checkbox. Swipe left to delete when [onDelete] is provided.
///
/// The card only *displays* an event and reports taps through callbacks;
/// it never changes data itself, so it can be reused on every screen.
class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.event,
    this.onTap,
    this.onToggleCompleted,
    this.onDelete,
  });

  final CampusEvent event;
  final VoidCallback? onTap;
  final VoidCallback? onToggleCompleted;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final card = _buildCard(context);
    if (onDelete == null) return card;

    return Dismissible(
      key: ValueKey('dismiss-${event.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete!(),
      background: _DeleteBackground(),
      child: card,
    );
  }

  Widget _buildCard(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final done = event.isCompleted;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 5, color: event.category.color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          decoration: done ? TextDecoration.lineThrough : null,
                          color: done ? muted : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      _InfoLine(
                        icon: Icons.schedule,
                        text: DateFormatting.eventWhen(event),
                      ),
                      if (event.hasLocation)
                        _InfoLine(
                          icon: event.coordinates != null
                              ? Icons.place
                              : Icons.place_outlined,
                          text: event.locationLabel,
                        ),
                      const SizedBox(height: 8),
                      CategoryChip(event.category),
                    ],
                  ),
                ),
              ),
              if (onToggleCompleted != null)
                Center(
                  child: Checkbox(
                    value: done,
                    onChanged: (_) => onToggleCompleted!(),
                    shape: const CircleBorder(),
                    semanticLabel: done ? 'Mark as not done' : 'Mark as done',
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeleteBackground extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 24),
      child: Icon(Icons.delete_outline, color: scheme.onErrorContainer),
    );
  }
}
