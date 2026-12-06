import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/event.dart';
import '../providers/event_providers.dart';

Future<void> loadEvents() async {
  SharedPreferences prefs = await SharedPreferences.getInstance();
  String? data = prefs.getString('events');
  if (data != null) {
    List list = jsonDecode(data);
    events = list.map((e) => CampusEvent.fromJson(e)).toList();
  }
}

Future<void> saveEvents() async {
  SharedPreferences prefs = await SharedPreferences.getInstance();
  List list = events.map((e) => e.toJson()).toList();
  await prefs.setString('events', jsonEncode(list));
}
