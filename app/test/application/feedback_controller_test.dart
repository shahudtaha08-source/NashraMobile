import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:meri_nashra/application/feedback_controller.dart';
import 'package:meri_nashra/application/feedback_store.dart';
import 'package:meri_nashra/domain/entities/chat_enums.dart';
import 'package:meri_nashra/domain/entities/message.dart';

class _MemoryStore implements FeedbackStore {
  Map<String, ReplyRating> saved = {};

  @override
  Future<Map<String, ReplyRating>> load() async => Map.of(saved);

  @override
  Future<void> save(Map<String, ReplyRating> ratings) async =>
      saved = Map.of(ratings);
}

Message _m(String id, MessageRole role, String text, int i) => Message(
      id: id,
      userId: 'u',
      conversationId: 'c',
      deviceId: 'd',
      role: role,
      content: text,
      createdAtUtc: DateTime.utc(2026, 1, 1, 0, i),
      updatedAtUtc: DateTime.utc(2026, 1, 1, 0, i),
      modelSource: ModelSource.unknown,
      modelIdentifier: null,
      syncStatus: SyncStatus.localOnly,
    );

void main() {
  test('rating is saved, and tapping the same rating again removes it',
      () async {
    final store = _MemoryStore();
    final c = FeedbackController(store);

    await c.rate('a1', ReplyRating.up);
    expect(c.ratingFor('a1'), ReplyRating.up);
    expect(store.saved['a1'], ReplyRating.up);

    await c.rate('a1', ReplyRating.down); // change
    expect(c.ratingFor('a1'), ReplyRating.down);

    await c.rate('a1', ReplyRating.down); // same again: remove
    expect(c.ratingFor('a1'), isNull);
    expect(store.saved, isEmpty);
  });

  test('ratings come back after a reload', () async {
    final store = _MemoryStore()..saved = {'a1': ReplyRating.up};
    final c = FeedbackController(store);
    await c.load();
    expect(c.ratingFor('a1'), ReplyRating.up);
    expect(c.ratedCount, 1);
  });

  test('export writes one JSON line per rated reply with its user message',
      () async {
    final c = FeedbackController(_MemoryStore());
    final history = [
      _m('u1', MessageRole.user, 'Assalamalaikum', 0),
      _m('a1', MessageRole.assistant, 'Wa alaikum assalam. Kaise ho?', 1),
      _m('u2', MessageRole.user, 'theek hoon', 2),
      _m('u3', MessageRole.user, 'aap sunao', 3),
      _m('a2', MessageRole.assistant, 'Main bhi theek hoon.', 4),
      _m('u4', MessageRole.user, 'acha', 5),
      _m('a3', MessageRole.assistant, 'Hmm.', 6),
    ];
    await c.rate('a1', ReplyRating.up);
    await c.rate('a2', ReplyRating.down);

    final lines = c.exportJsonl(history).split('\n');
    expect(lines.length, 2);

    final first = jsonDecode(lines[0]) as Map<String, dynamic>;
    expect(first['rating'], 'up');
    expect((first['messages'] as List).first['content'], 'Assalamalaikum');
    expect((first['messages'] as List).last['content'],
        'Wa alaikum assalam. Kaise ho?');

    final second = jsonDecode(lines[1]) as Map<String, dynamic>;
    expect(second['rating'], 'down');
    expect((second['messages'] as List).first['content'], 'theek hoon\naap sunao');
  });

  test('export is empty when nothing is rated', () {
    final c = FeedbackController(_MemoryStore());
    expect(c.exportJsonl([_m('a1', MessageRole.assistant, 'hi', 0)]), isEmpty);
  });
}
