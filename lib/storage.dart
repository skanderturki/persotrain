import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'boxing.dart';

/// All data lives on-device in SharedPreferences. Nothing leaves the phone.
class Storage {
  static const _weightsKey = 'weights';
  static const _partsKey = 'selected_parts';
  static const _boxingKey = 'boxing_settings';
  static const _ackKey = 'acknowledged_v1';

  /// The first-start data and health notice was accepted.
  static Future<bool> loadAcknowledged() async =>
      (await SharedPreferences.getInstance()).getBool(_ackKey) ?? false;

  static Future<void> saveAcknowledged() async =>
      (await SharedPreferences.getInstance()).setBool(_ackKey, true);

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

  static Future<BoxingSettings> loadBoxingSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_boxingKey);
    if (raw == null) return const BoxingSettings();
    try {
      return BoxingSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const BoxingSettings();
    }
  }

  static Future<void> saveBoxingSettings(BoxingSettings s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_boxingKey, jsonEncode(s.toJson()));
  }
}
