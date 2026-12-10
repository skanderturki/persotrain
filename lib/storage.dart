import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// All data lives on-device in SharedPreferences. Nothing leaves the phone.
class Storage {
  static const _weightsKey = 'weights';
  static const _partsKey = 'selected_parts';

  static String dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static Future<Map<String, double>> loadWeights() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_weightsKey);
    if (raw == null) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map((k, v) => MapEntry(k, (v as num).toDouble()));
  }

  static Future<void> saveWeights(Map<String, double> weights) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_weightsKey, jsonEncode(weights));
  }

  static Future<Set<String>> loadSelectedParts() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_partsKey) ?? const []).toSet();
  }

  static Future<void> saveSelectedParts(Set<String> parts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_partsKey, parts.toList());
  }
}
