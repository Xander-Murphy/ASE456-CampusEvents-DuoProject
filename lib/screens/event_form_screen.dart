import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/event.dart';
import '../models/geo_point.dart';
import '../providers/event_providers.dart';
import '../utils/date_formatting.dart';
import '../widgets/category_chip.dart';
import '../widgets/location_map.dart';
import 'location_picker_screen.dart';

/// Create a new event, or edit an existing one when [event] is given.
class EventFormScreen extends StatefulWidget {
  const EventFormScreen({super.key, this.event, this.initialDate});

  final CampusEvent? event;
  final DateTime? initialDate;

  bool get isEditing => event != null;

  /// Opens the form as a full-screen page.
  static Future<void> open(
    BuildContext context, {
    CampusEvent? event,
    DateTime? initialDate,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => EventFormScreen(event: event, initialDate: initialDate),
      ),
    );
  }

  @override
  State<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends State<EventFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  late EventCategory _category;
  late DateTime _date;
  late TimeOfDay _startTime;
  TimeOfDay? _endTime;
  late String _locationName;
  GeoPoint? _coordinates;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.event;
    _titleController = TextEditingController(text: e?.title ?? '');
    _locationName = e?.location ?? '';
    _coordinates = e?.coordinates;
    _descriptionController = TextEditingController(text: e?.description ?? '');
    _category = e?.category ?? EventCategory.classSession;

    final start = e?.start ?? _defaultStart(widget.initialDate);
    _date = DateTime(start.year, start.month, start.day);
    _startTime = TimeOfDay.fromDateTime(start);
    _endTime = e?.end == null ? null : TimeOfDay.fromDateTime(e!.end!);
  }

  /// Next full hour today, or 9:00 AM on a picked calendar day.
  static DateTime _defaultStart(DateTime? day) {
    if (day != null) return DateTime(day.year, day.month, day.day, 9);
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, now.hour + 1);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  DateTime _combine(TimeOfDay time) =>
      DateTime(_date.year, _date.month, _date.day, time.hour, time.minute);

  DateTime get _start => _combine(_startTime);
  DateTime? get _end => _endTime == null ? null : _combine(_endTime!);

  // ---- Pickers -------------------------------------------------------------

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(context: context, initialTime: _startTime);
    if (picked != null) setState(() => _startTime = picked);
  }

  Future<void> _pickEndTime() async {
    final initial = _endTime ??
        TimeOfDay.fromDateTime(_start.add(const Duration(hours: 1)));
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) setState(() => _endTime = picked);
  }

  // ---- Save / delete -------------------------------------------------------

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final end = _end;
    if (end != null && end.isBefore(_start)) {
      _showError('End time must be after the start time.');
      return;
    }

    setState(() => _saving = true);
    final provider = context.read<EventProvider>();
    final existing = widget.event;

    try {
      if (existing == null) {
        await provider.addEvent(CampusEvent.create(
          title: _titleController.text,
          start: _start,
          end: end,
          category: _category,
          location: _locationName,
          coordinates: _coordinates,
          description: _descriptionController.text,
        ));
      } else {
        await provider.updateEvent(existing.copyWith(
          title: _titleController.text.trim(),
          start: _start,
          end: end,
          clearEnd: end == null,
          category: _category,
          location: _locationName.trim(),
          coordinates: _coordinates,
          clearCoordinates: _coordinates == null,
          description: _descriptionController.text.trim(),
        ));
      }
      if (mounted) Navigator.of(context).pop();
    } on ArgumentError catch (e) {
      _showError(e.message?.toString() ?? 'Please check the event details.');
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickLocation() async {
    final picked = await LocationPickerScreen.open(
      context,
      initialName: _locationName,
      initialPoint: _coordinates,
      suggestedCenter: _recentPinnedPlace(),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _locationName = picked.name;
      _coordinates = picked.point;
    });
  }

  /// The pin of the most recent event that has one, so the map opens near
  /// campus instead of zoomed out.
  GeoPoint? _recentPinnedPlace() {
    for (final event in context.read<EventProvider>().events.reversed) {
      if (event.coordinates != null) return event.coordinates;
    }
    return null;
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete event?'),
        content: Text('"${widget.event!.title}" will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await context.read<EventProvider>().deleteEvent(widget.event!.id);
    if (mounted) Navigator.of(context).pop();
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  // ---- UI ------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Event' : 'New Event'),
        actions: [
          if (widget.isEditing)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: _saving ? null : _delete,
            ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: const Text('Save'),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleController,
              autofocus: !widget.isEditing,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Title',
                hintText: 'e.g. Database Class',
                border: OutlineInputBorder(),
              ),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Please enter a title'
                  : null,
            ),
            const SizedBox(height: 20),
            const _SectionLabel('Category'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final category in EventCategory.values)
                  CategoryChip.selectable(
                    category,
                    selected: category == _category,
                    onSelected: (_) => setState(() => _category = category),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            const _SectionLabel('When'),
            _PickerTile(
              icon: Icons.calendar_today_outlined,
              label: DateFormatting.longDay(_date),
              onTap: _pickDate,
            ),
            Row(
              children: [
                Expanded(
                  child: _PickerTile(
                    icon: Icons.schedule,
                    label: 'Starts ${_startTime.format(context)}',
                    onTap: _pickStartTime,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _PickerTile(
                    icon: Icons.schedule_outlined,
                    label: _endTime == null
                        ? 'Add end time'
                        : 'Ends ${_endTime!.format(context)}',
                    onTap: _pickEndTime,
                    trailing: _endTime == null
                        ? null
                        : IconButton(
                            tooltip: 'Remove end time',
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () => setState(() => _endTime = null),
                          ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const _SectionLabel('Where'),
            _LocationField(
              name: _locationName,
              coordinates: _coordinates,
              onPick: _pickLocation,
              onClear: () => setState(() {
                _locationName = '';
                _coordinates = null;
              }),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              minLines: 3,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: Theme.of(context).textTheme.labelLarge),
      );
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(icon, size: 20, color: scheme.primary),
                const SizedBox(width: 10),
                Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
                if (trailing != null) trailing!,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The form's location row: the place's name (tap to open the map picker)
/// and, once it's pinned, a small map preview.
class _LocationField extends StatelessWidget {
  const _LocationField({
    required this.name,
    required this.coordinates,
    required this.onPick,
    required this.onClear,
  });

  final String name;
  final GeoPoint? coordinates;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final point = coordinates;
    final hasLocation = name.isNotEmpty || point != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PickerTile(
          icon: point != null ? Icons.place : Icons.place_outlined,
          label: hasLocation
              ? (name.isNotEmpty ? name : 'Pinned location')
              : 'Add location (optional)',
          onTap: onPick,
          trailing: hasLocation
              ? IconButton(
                  tooltip: 'Remove location',
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: onClear,
                )
              : null,
        ),
        if (point != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 160,
              // Tapping the preview opens the picker; the preview itself
              // doesn't move. The key redraws it when the pin changes.
              child: GestureDetector(
                onTap: onPick,
                child: AbsorbPointer(
                  child: LocationMap(
                    key: ValueKey(point),
                    center: point,
                    zoom: 16,
                    pin: point,
                    interactive: false,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
