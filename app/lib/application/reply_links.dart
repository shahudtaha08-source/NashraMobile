import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class ReplyLinkStore {
  Future<Map<String, String>> load();
  Future<void> save(Map<String, String> links);
}

/// `{messageId: quotedMessageId}` as one JSON string on the phone.
class SharedPreferencesReplyLinkStore implements ReplyLinkStore {
  static const _key = 'reply.links';

  @override
  Future<Map<String, String>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return {
        for (final e in decoded.entries)
          if (e.value is String) e.key: e.value as String,
      };
    } catch (_) {
      return {};
    }
  }

  @override
  Future<void> save(Map<String, String> links) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(links));
  }
}

/// Which earlier message each of the user's messages is a reply to.
class ReplyLinks extends ChangeNotifier {
  ReplyLinks(this._store);

  static const int maxLinks = 500;

  final ReplyLinkStore _store;
  final Map<String, String> _links = {};

  String? quotedIdFor(String messageId) => _links[messageId];

  Future<void> load() async {
    _links
      ..clear()
      ..addAll(await _store.load());
    notifyListeners();
  }

  Future<void> link(String messageId, String quotedId) async {
    _links[messageId] = quotedId;
    while (_links.length > maxLinks) {
      _links.remove(_links.keys.first);
    }
    notifyListeners();
    await _store.save(Map.of(_links));
  }
}
