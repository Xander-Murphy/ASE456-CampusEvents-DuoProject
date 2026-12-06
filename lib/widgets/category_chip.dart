import 'package:flutter/material.dart';

import '../models/event.dart';

/// Shows an [EventCategory] in its color.
///
/// Two forms share one widget:
/// * `CategoryChip(category)` — a small read-only badge (used on cards).
/// * `CategoryChip.selectable(...)` — a tappable filter/choice chip
///   (used on the Events filters and in the event form).
class CategoryChip extends StatelessWidget {
  const CategoryChip(this.category, {super.key})
      : selected = false,
        onSelected = null;

  const CategoryChip.selectable(
    this.category, {
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final EventCategory category;
  final bool selected;
  final ValueChanged<bool>? onSelected;

  bool get _isInteractive => onSelected != null;

  @override
  Widget build(BuildContext context) =>
      _isInteractive ? _buildSelectable(context) : _buildBadge(context);

  Widget _buildBadge(BuildContext context) {
    final color = category.color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(category.icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            category.label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectable(BuildContext context) {
    final color = category.color;
    return FilterChip(
      avatar: Icon(category.icon, size: 18, color: selected ? Colors.white : color),
      label: Text(category.label),
      selected: selected,
      showCheckmark: false,
      onSelected: onSelected,
      selectedColor: color,
      labelStyle: TextStyle(
        color: selected ? Colors.white : null,
        fontWeight: selected ? FontWeight.w600 : null,
      ),
      side: BorderSide(color: color.withValues(alpha: selected ? 1.0 : 0.4)),
    );
  }
}
