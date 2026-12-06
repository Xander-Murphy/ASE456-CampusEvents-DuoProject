import 'package:flutter/material.dart';

import '../models/event.dart';

class CategoryChip extends StatelessWidget {
  final EventCategory category;

  const CategoryChip({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(category.icon, size: 18),
      label: Text(category.label),
    );
  }
}
