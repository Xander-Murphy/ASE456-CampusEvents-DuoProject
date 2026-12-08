import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/event_providers.dart';
import '../providers/settings_provider.dart';

/// Appearance, data management and app info.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const String appVersion = '1.0.0';

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EventProvider>();
    final total = provider.events.length;
    final completed = provider.completedCount;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const _GroupHeader('Appearance'),
          const _ThemeModeSelector(),
          const Divider(),
          const _GroupHeader('Your data'),
          ListTile(
            leading: const Icon(Icons.event_note_outlined),
            title: const Text('Saved events'),
            trailing: Text('$total', style: Theme.of(context).textTheme.titleMedium),
          ),
          ListTile(
            leading: const Icon(Icons.cleaning_services_outlined),
            title: const Text('Clear completed events'),
            subtitle: Text('$completed completed'),
            enabled: completed > 0,
            onTap: () => _clearCompleted(context),
          ),
          ListTile(
            leading: Icon(Icons.delete_forever_outlined,
                color: Theme.of(context).colorScheme.error),
            title: Text('Delete all events',
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
            subtitle: const Text('This cannot be undone'),
            enabled: total > 0,
            onTap: () => _clearAll(context),
          ),
          const Divider(),
          const _GroupHeader('Coming soon'),
          const ListTile(
            leading: Icon(Icons.notifications_outlined),
            title: Text('Event reminders'),
            subtitle: Text('Get notified before events start'),
            enabled: false,
          ),
          const Divider(),
          const _GroupHeader('About'),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Campus Event Planner'),
            subtitle: const Text('Version $appVersion'),
            onTap: () => showAboutDialog(
              context: context,
              applicationName: 'Campus Event Planner',
              applicationVersion: appVersion,
              applicationLegalese: 'Xander Murphy & Joseph Gallucci',
              children: const [
                SizedBox(height: 12),
                Text('One simple place for students to manage their campus life.'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _clearCompleted(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final removed = await context.read<EventProvider>().clearCompleted();
    messenger.showSnackBar(
      SnackBar(content: Text('Removed $removed completed event${removed == 1 ? '' : 's'}')),
    );
  }

  Future<void> _clearAll(BuildContext context) async {
    final provider = context.read<EventProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete all events?'),
        content: const Text('Every event will be permanently removed from this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete all'),
          ),
        ],
      ),
    );
    if (confirmed == true) await provider.clearAll();
  }
}

/// Display text and icon for each theme choice, kept next to the value so
/// the selector just loops over [ThemeMode.values].
extension _ThemeModeDisplay on ThemeMode {
  String get label => switch (this) {
        ThemeMode.system => 'System',
        ThemeMode.light => 'Light',
        ThemeMode.dark => 'Dark',
      };

  IconData get icon => switch (this) {
        ThemeMode.system => Icons.brightness_auto_outlined,
        ThemeMode.light => Icons.light_mode_outlined,
        ThemeMode.dark => Icons.dark_mode_outlined,
      };
}

/// Lets the student choose light, dark, or follow the phone's setting.
class _ThemeModeSelector extends StatelessWidget {
  const _ThemeModeSelector();

  @override
  Widget build(BuildContext context) {
    final current = context.select<SettingsProvider, ThemeMode>(
      (settings) => settings.themeMode,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ListTile(
          leading: Icon(Icons.palette_outlined),
          title: Text('Theme'),
          subtitle: Text('System follows your phone\'s light/dark setting'),
        ),
        // Full width under the tile so all three choices fit on small phones.
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: [
              for (final mode in ThemeMode.values)
                ButtonSegment(
                  value: mode,
                  icon: Icon(mode.icon),
                  label: Text(mode.label),
                ),
            ],
            selected: {current},
            onSelectionChanged: (selection) =>
                context.read<SettingsProvider>().setThemeMode(selection.single),
          ),
        ),
      ],
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(
          text.toUpperCase(),
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                letterSpacing: 0.8,
              ),
        ),
      );
}
