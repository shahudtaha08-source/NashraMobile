import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:meri_nashra/ai/reply_provider.dart';
import 'package:meri_nashra/ai/unavailable_reply_provider.dart';
import 'package:meri_nashra/application/chat_controller.dart';
import 'package:meri_nashra/domain/entities/chat_enums.dart';
import 'package:meri_nashra/domain/entities/message.dart';

import '../support/in_memory_repositories.dart';

class _HangProvider implements ReplyProvider {
  @override
  Future<ReplyResult> reply(List<Message> history) =>
      Completer<ReplyResult>().future;
}

class _EchoProvider implements ReplyProvider {
  @override
  Future<ReplyResult> reply(List<Message> history) async => ReplyResult(
        text: 'echo:${history.last.content}',
        modelIdentifier: 'test-model',
      );
}

void main() {
  late InMemoryMessageRepository messages;
  late InMemoryConversationRepository conversations;

  setUp(() {
    messages = InMemoryMessageRepository();
    conversations = InMemoryConversationRepository();
  });

  ChatController build(ReplyProvider provider) => ChatController(
        messages: messages,
        conversations: conversations,
        provider: provider,
      );

  test('a fresh chat has no messages at all', () async {
    final chat = build(const UnavailableReplyProvider());
    await chat.load();

    expect(chat.isReady, isTrue);
    expect(chat.history, isEmpty);
  });

  test('send stores the user message and the provider reply', () async {
    final chat = build(_EchoProvider());
    await chat.load();
    await chat.send('  hello  ');

    expect(chat.history.map((m) => m.content), ['hello', 'echo:hello']);
    expect(chat.history.last.role, MessageRole.assistant);
    expect(chat.history.last.modelIdentifier, 'test-model');
    expect(chat.errorText, isNull);
  });

  test('without a model the user message is kept and no reply is invented',
      () async {
    final chat = build(const UnavailableReplyProvider());
    await chat.load();
    await chat.send('hello');

    expect(chat.history.map((m) => m.content), ['hello']);
    expect(chat.errorText, isNotNull);
    expect(chat.isReplying, isFalse);
  });

  test('history survives reopening the controller', () async {
    final first = build(_EchoProvider());
    await first.load();
    await first.send('one');

    final second = build(_EchoProvider());
    await second.load();

    expect(second.history.map((m) => m.content), ['one', 'echo:one']);
  });

  test('blank input is ignored', () async {
    final chat = build(_EchoProvider());
    await chat.load();
    await chat.send('   ');

    expect(chat.history, isEmpty);
  });

  test('a provider that never answers ends in a visible error', () async {
    final chat = ChatController(
      messages: messages,
      conversations: conversations,
      provider: _HangProvider(),
      replyTimeout: const Duration(milliseconds: 50),
    );
    await chat.load();
    await chat.send('hello');

    expect(chat.isReplying, isFalse);
    expect(chat.errorText, contains('nahi aaya'));
    expect(chat.history.map((m) => m.content), ['hello']);
  });

  test('clear removes every message and it stays cleared after a reload',
      () async {
    final chat = build(_EchoProvider());
    await chat.load();
    await chat.send('one');
    expect(chat.history.length, 2);

    await chat.clear();
    expect(chat.history, isEmpty);
    expect(chat.errorText, isNull);

    final reopened = build(_EchoProvider());
    await reopened.load();
    expect(reopened.history, isEmpty);

    await reopened.send('fresh start');
    expect(reopened.history.first.content, 'fresh start');
  });
}
