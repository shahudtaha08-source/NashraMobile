import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../domain/entities/chat_enums.dart';
import '../domain/entities/message.dart';
import 'feedback_store.dart';

/// Thumbs up / down on Nashra's replies, kept on the phone.
class FeedbackController extends ChangeNotifier {
  FeedbackController(this._store);

  final FeedbackStore _store;
  final Map<String, ReplyRating> _ratings = {};

  ReplyRating? ratingFor(String messageId) => _ratings[messageId];
  int get ratedCount => _ratings.length;

  Future<void> load() async {
    _ratings
      ..clear()
      ..addAll(await _store.load());
    notifyListeners();
  }

  /// Tapping the same rating again removes it.
  Future<void> rate(String messageId, ReplyRating rating) async {
    if (_ratings[messageId] == rating) {
      _ratings.remove(messageId);
    } else {
      _ratings[messageId] = rating;
    }
    notifyListeners();
    await _store.save(Map.of(_ratings));
  }

  /// One JSON object per rated reply:
  /// `{"rating":"up","messages":[{"role":"user",...},{"role":"assistant",...}]}`
  /// Empty string when nothing in [history] is rated.
  String exportJsonl(List<Message> history) {
    final lines = <String>[];
    for (var i = 0; i < history.length; i++) {
      final reply = history[i];
      final rating = _ratings[reply.id];
      if (reply.role != MessageRole.assistant || rating == null) continue;

      final userParts = <String>[];
      var j = i - 1;
      while (j >= 0 && history[j].role == MessageRole.user) {
        userParts.insert(0, history[j].content.trim());
        j--;
      }
      if (userParts.isEmpty) continue;

      lines.add(
        jsonEncode({
          'rating': rating.name,
          'messages': [
            {'role': 'user', 'content': userParts.join('\n')},
            {'role': 'assistant', 'content': reply.content.trim()},
          ],
        }),
      );
    }
    return lines.join('\n');
  }
}
