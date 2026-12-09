import 'package:flutter_test/flutter_test.dart';
import 'package:meri_nashra/ai/history_prep.dart';
import 'package:meri_nashra/domain/entities/chat_enums.dart';
import 'package:meri_nashra/domain/entities/message.dart';

Message _m(MessageRole role, String text, int i) => Message(
      id: 'm$i',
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

const _user = MessageRole.user;
const _bot = MessageRole.assistant;

void main() {
  test('single new message has empty context', () {
    final t = prepareTurn([_m(_user, 'hi', 0)]);
    expect(t.context, isEmpty);
    expect(t.newest, 'hi');
  });

  test('earlier turns become context, newest is the last user message', () {
    final t = prepareTurn([
      _m(_user, 'a', 0),
      _m(_bot, 'b', 1),
      _m(_user, 'c', 2),
    ]);
    expect(t.context, const [
      TurnMessage(isUser: true, text: 'a'),
      TurnMessage(isUser: false, text: 'b'),
    ]);
    expect(t.newest, 'c');
  });

  test('unanswered user messages are joined into one', () {
    final t = prepareTurn([
      _m(_user, 'one', 0),
      _m(_user, 'two', 1),
      _m(_user, 'three', 2),
    ]);
    expect(t.context, isEmpty);
    expect(t.newest, 'one\ntwo\nthree');
  });

  test('consecutive same-role messages in context are merged', () {
    final t = prepareTurn([
      _m(_user, 'x', 0),
      _m(_user, 'y', 1),
      _m(_bot, 'z', 2),
      _m(_user, 'now', 3),
    ]);
    expect(t.context, const [
      TurnMessage(isUser: true, text: 'x\ny'),
      TurnMessage(isUser: false, text: 'z'),
    ]);
    expect(t.newest, 'now');
  });

  test('context is trimmed to the limit and starts with a user message', () {
    final history = <Message>[];
    for (var i = 0; i < 10; i++) {
      history.add(_m(i.isEven ? _user : _bot, 'm$i', i));
    }
    history.add(_m(_user, 'latest', 10));
    final t = prepareTurn(history, maxContextMessages: 5);
    expect(t.context.first.isUser, isTrue);
    expect(t.context.length, lessThanOrEqualTo(5));
    expect(t.newest, 'latest');
  });

  test('system messages are ignored', () {
    final t = prepareTurn([
      _m(MessageRole.system, 'sys', 0),
      _m(_user, 'a', 1),
      _m(_bot, 'b', 2),
      _m(_user, 'c', 3),
    ]);
    expect(t.context.map((m) => m.text), ['a', 'b']);
  });

  test('repeated salam openings are dropped when the user did not greet', () {
    final t = prepareTurn([
      _m(_user, 'Assalamalaikum', 0),
      _m(_bot, 'Wa alaikum assalam. Kaise ho?', 1),
      _m(_user, 'Alhamdulillah theek hoon', 2),
      _m(_bot, 'Wa alaikum assalam. Main bhi theek hoon.', 3),
      _m(_user, 'college gaya tha', 4),
    ]);
    expect(t.context[1].text, 'Wa alaikum assalam. Kaise ho?'); // user greeted
    expect(t.context[3].text, 'Main bhi theek hoon.'); // opening removed
    expect(t.newest, 'college gaya tha');
  });

  test('a reply that is only a salam is kept as it is', () {
    final t = prepareTurn([
      _m(_user, 'hello', 0),
      _m(_bot, 'Wa alaikum assalam', 1),
      _m(_user, 'ok', 2),
    ]);
    expect(t.context[1].text, 'Wa alaikum assalam');
  });

  test('salam spellings are recognised on both sides', () {
    final t = prepareTurn([
      _m(_user, 'Salaam', 0),
      _m(_bot, 'Wassalam. Kaise ho?', 1),
      _m(_user, 'theek hoon', 2),
      _m(_bot, 'Walaikum assalam. Achha hai.', 3),
      _m(_user, 'aur sunao', 4),
    ]);
    expect(t.context[1].text, 'Wassalam. Kaise ho?'); // user greeted
    expect(t.context[3].text, 'Achha hai.'); // not a greeting: opening removed
  });
}
