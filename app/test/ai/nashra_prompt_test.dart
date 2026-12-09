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
}
