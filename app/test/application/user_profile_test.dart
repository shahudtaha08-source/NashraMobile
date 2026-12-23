import 'package:flutter_test/flutter_test.dart';
import 'package:meri_nashra/application/checkin_schedule.dart';
import 'package:meri_nashra/application/user_profile.dart';

void main() {
  test('empty profile gives no facts', () {
    expect(UserProfile.empty.toFacts(), isEmpty);
  });

  test('name and male gender become facts', () {
    final facts = const UserProfile(name: ' Taha ', gender: UserGender.male)
        .toFacts();
    expect(facts.first, 'Name: Taha');
    expect(facts[1], contains('The user is male'));
    expect(facts[1], contains('kar rahe ho'));
  });

  test('female gender asks for feminine forms', () {
    final facts =
        const UserProfile(gender: UserGender.female).toFacts();
    expect(facts.single, contains('The user is female'));
    expect(facts.single, contains('kar rahi ho'));
  });

  test('notes become one fact per non-blank line', () {
    final facts =
        const UserProfile(notes: 'Engineering student\n\n  Likes chai  \n')
            .toFacts();
    expect(facts, ['Engineering student', 'Likes chai']);
  });

  test('notes are capped in count and length', () {
    final many = List.generate(50, (i) => 'fact $i').join('\n');
    expect(UserProfile(notes: many).toFacts().length, UserProfile.maxNotes);

    final long = 'x' * 500;
    expect(UserProfile(notes: long).toFacts().single.length,
        UserProfile.maxNoteLength);
  });

  test('sampling is off by default and copyWith can turn it on', () {
    expect(UserProfile.empty.useSampling, isFalse);
    expect(UserProfile.empty.copyWith(useSampling: true).useSampling, isTrue);
  });

  test('reminders are off by default and copyWith can turn them on', () {
    expect(UserProfile.empty.remindersEnabled, isFalse);
    expect(
      UserProfile.empty.copyWith(remindersEnabled: true).remindersEnabled,
      isTrue,
    );
  });

  test('reminder times default to every 3 hours and can be replaced', () {
    expect(UserProfile.empty.reminderMinutes, defaultCheckInMinutes);
    expect(
      UserProfile.empty.copyWith(reminderMinutes: [480]).reminderMinutes,
      [480],
    );
  });

  test('follow-ups are off by default and copyWith can turn them on', () {
    expect(UserProfile.empty.followUpsEnabled, isFalse);
    expect(
      UserProfile.empty.copyWith(followUpsEnabled: true).followUpsEnabled,
      isTrue,
    );
  });

  test('copyWith changes only what is given', () {
    const p = UserProfile(name: 'A', gender: UserGender.male, notes: 'n');
    final q = p.copyWith(name: 'B');
    expect(q.name, 'B');
    expect(q.gender, UserGender.male);
    expect(q.notes, 'n');
  });
}
