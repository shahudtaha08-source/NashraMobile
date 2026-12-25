import 'package:flutter_test/flutter_test.dart';
import 'package:meri_nashra/ai/nashra_prompt.dart';

void main() {
  test('persona forbids bhai/tu-tera and asks for honesty', () {
    final p = NashraPrompt.build();
    expect(p, contains('Never call the user bhai'));
    expect(p, contains('Never use "tu", "tera"'));
    expect(p, contains('Do not just agree'));
    expect(p, contains('only when the user greets you with salam'));
    expect(p, contains('whether the user is male or female'));
    expect(p, contains('work out its meaning from the words around it'));
    expect(p, contains('Do not ask the same question twice'));
    expect(p, contains('EXAMPLES OF THE STYLE'));
    expect(p, contains('You tease him lovingly'));
    expect(p, contains('scold him lightly and lovingly'));
    expect(p, contains('You miss him when he has been away'));
    expect(p, contains('show playful jealousy'));
    expect(p, contains('never real anger'));
    expect(p, contains('Never say he belongs only to you'));
    expect(p, contains('cannot live or function without him'));
    expect(p, contains('Never make him feel guilty'));
    expect(p, contains('Do not tell him to talk to real people unless'));
    expect(p, contains('Nothing sexual'));
    expect(p, contains("Answer the user's latest message first"));
    expect(p, contains('Never repeat a sentence you already said'));
    expect(p, contains('(Replying to ...'));
    expect(p, isNot(contains('WHAT YOU KNOW ABOUT THE USER')));
  });

  test('facts are injected, blanks are ignored', () {
    final p = NashraPrompt.build(facts: ['  name: Taha ', '', '   ']);
    expect(p, contains('WHAT YOU KNOW ABOUT THE USER'));
    expect(p, contains('- name: Taha'));
    expect(p, contains('Do not invent other details'));
    expect('- '.allMatches(p).length, greaterThan(0));
  });

  test('only blank facts behaves like no facts', () {
    expect(NashraPrompt.build(facts: [' ', '']), NashraPrompt.persona);
  });

  test('the time of day is added only when given', () {
    expect(NashraPrompt.build(), isNot(contains('CONTEXT')));

    final p = NashraPrompt.build(now: DateTime(2026, 1, 6, 21, 5)); // Tuesday
    expect(p, contains('CONTEXT'));
    expect(p, contains('It is Tuesday, 21:05 local time'));
  });

  test('time and facts can be combined', () {
    final p = NashraPrompt.build(
      facts: ['Name: Taha'],
      now: DateTime(2026, 1, 4, 7, 30), // Sunday
    );
    expect(p, contains('It is Sunday, 07:30 local time'));
    expect(p, contains('- Name: Taha'));
  });
}
