import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/live_location.dart';

/// Persists ONLY the latest pending coordinate locally when offline.
/// Never accumulates historical coordinates.
class OfflineLocationQueue {
  static const String _key = 'montfort_latest_pending_live_location';

  Future<void> saveLatestPending(LiveLocation location) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(location.toJsonMap()));
  }

  Future<LiveLocation?> getLatestPending() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final busId = (map['busId'] as String?) ?? '';
      return LiveLocation.fromMap(busId, map);
    } catch (_) {
      return null;
    }
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
