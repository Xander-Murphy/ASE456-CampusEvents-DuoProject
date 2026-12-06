import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/event_providers.dart';
import '../utils/date_formatting.dart';
import '../widgets/event_list.dart';

/// Landing tab: a quick summary of today plus every upcoming event.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EventProvider>();
    final now = DateTime.now();
    final upcoming = provider.upcoming(now: now);
    final todayCount = provider.eventsOn(now).where((e) => !e.isCompleted).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Campus Event Planner')),
      body: provider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : EventList(
              events: upcoming,
              header: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _TodaySummary(
                    date: now,
                    todayCount: todayCount,
                    upcomingCount: upcoming.length,
                  ),
                  const _SectionHeader('Upcoming Events'),
                ],
              ),
              emptyState: const EmptyState(
                icon: Icons.event_available_outlined,
                title: "You're all caught up",
                message: 'Tap + to add a class, assignment or club meeting.',
              ),
            ),
    );
  }
}

class _TodaySummary extends StatelessWidget {
  const _TodaySummary({
    required this.date,
    required this.todayCount,
    required this.upcomingCount,
  });

  final DateTime date;
  final int todayCount;
  final int upcomingCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final todayText = switch (todayCount) {
      0 => 'Nothing on today',
      1 => '1 event today',
      _ => '$todayCount events today',
    };

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            DateFormatting.longDay(date),
            style: theme.textTheme.labelLarge
                ?.copyWith(color: scheme.onPrimaryContainer.withValues(alpha: 0.8)),
          ),
          const SizedBox(height: 6),
          Text(
            todayText,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: scheme.onPrimaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$upcomingCount upcoming in total',
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: scheme.onPrimaryContainer),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
        child: Text(text, style: Theme.of(context).textTheme.titleMedium),
      );
}
