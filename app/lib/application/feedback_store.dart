import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

enum ReplyRating { up, down }

abstract interface class FeedbackStore {
  Future<Map<String, ReplyRating>> load();
  Future<void> save(Map<String, ReplyRating> ratings);
}

/// Keeps `{messageId: "up" | "down"}` as one JSON string on the phone.
class SharedPreferencesFeedbackStore implements FeedbackStore {
  static const _key = 'feedback.ratings';

  @override
  Future<Map<String, ReplyRating>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return {
        for (final entry in decoded.entries)
          if (entry.value == 'up')
            entry.key: ReplyRating.up
          else if (entry.value == 'down')
            entry.key: ReplyRating.down,
      };
    } catch (_) {
      return {};
    }
  }

  @override
  Future<void> save(Map<String, ReplyRating> ratings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({for (final e in ratings.entries) e.key: e.value.name}),
    );
  }
}
