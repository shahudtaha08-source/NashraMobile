import 'package:flutter_test/flutter_test.dart';
import 'package:meri_nashra/ai/reply_cleanup.dart';
import 'package:meri_nashra/application/user_profile.dart';

void main() {
  group('salam', () {
    test('recognises salam spellings', () {
      for (final t in ['Assalamalaikum', 'Salam', 'salaam', 'slm', 'ASSALAMUALAIKUM']) {
        expect(looksLikeSalam(t), isTrue, reason: t);
      }
      for (final t in ['Hellooo', 'college gaya tha', 'Alhamdulillah theek hoon']) {
        expect(looksLikeSalam(t), isFalse, reason: t);
      }
    });

    test('strips an opening salam but keeps the rest', () {
      expect(stripLeadingSalam('Wa alaikum assalam. Main theek hoon.'),
          'Main theek hoon.');
      expect(stripLeadingSalam('Walaikum assalam. Achha hai.'), 'Achha hai.');
      expect(stripLeadingSalam('Wassalam. Hello dear.'), 'Hello dear.');
      expect(stripLeadingSalam('Salam! Kaise ho?'), 'Kaise ho?');
    });

    test('keeps a reply that is only a salam, and unrelated text', () {
      expect(stripLeadingSalam('Wa alaikum assalam'), 'Wa alaikum assalam');
      expect(stripLeadingSalam('Main bhi theek hoon'), 'Main bhi theek hoon');
      expect(stripLeadingSalam('Arre wah, salam to bohot achha hai'),
          'Arre wah, salam to bohot achha hai');
    });
  });

  group('gender', () {
    test('male user: feminine second person becomes masculine', () {
      expect(matchUserGender('Tum kya kar rahi ho?', UserGender.male),
          'Tum kya kar rahe ho?');
      expect(matchUserGender('Tum thak gayi ho, kaisi ho?', UserGender.male),
          'Tum thak gaye ho, kaise ho?');
      expect(matchUserGender('Kaisi ho tum?', UserGender.male),
          'Kaise ho tum?');
    });

    test('female user: masculine second person becomes feminine', () {
      expect(matchUserGender('Tum kya kar rahe ho?', UserGender.female),
          'Tum kya kar rahi ho?');
      expect(matchUserGender('Tum aaye ho?', UserGender.female), 'Tum aayi ho?');
    });

    test('first person and unknown gender are left alone', () {
      expect(matchUserGender('Main sun rahi hoon.', UserGender.male),
          'Main sun rahi hoon.');
      expect(matchUserGender('Tum kya kar rahi ho?', UserGender.unspecified),
          'Tum kya kar rahi ho?');
    });
  });

  group('cleanReply', () {
    test('drops the salam only when the user did not greet', () {
      expect(
        cleanReply(
          userMessage: 'Hellooo',
          reply: 'Wa alaikum assalam. Tumhara din kaisa raha?',
        ),
        'Tumhara din kaisa raha?',
      );
      expect(
        cleanReply(
          userMessage: 'Assalamalaikum',
          reply: 'Wa alaikum assalam. Kaise ho?',
        ),
        'Wa alaikum assalam. Kaise ho?',
      );
    });

    test('applies the user gender too', () {
      expect(
        cleanReply(
          userMessage: 'projects hain bohot',
          reply: 'Tum kis project par kaam kar rahi ho?',
          gender: UserGender.male,
        ),
        'Tum kis project par kaam kar rahe ho?',
      );
    });
  });

  group('repeated sentences', () {
    const earlier = [
      'Main bhi tumse baat karke achhi feel kar rahi hoon. '
          'Tum batao, kya chal raha hai tumhara din?',
      'Fajr padhne ke baad sukoon toh milta hi hai.',
    ];

    test('drops lines she already said, keeps what is new', () {
      final cleaned = dropRepeatedSentences(
        'Mujhe khushi hui sun kar ke tum theek ho. '
        'Main bhi tumse baat karke bahut achhi feel karti hoon. '
        'Fajr padhne ke baad sukoon toh milta hi hai. '
        'Tumne khana nahi khaya, yeh theek nahi hai jaan.',
        earlier,
      );
      expect(
        cleaned,
        'Mujhe khushi hui sun kar ke tum theek ho. '
        'Tumne khana nahi khaya, yeh theek nahi hai jaan.',
      );
    });

    test('a reply made only of repeats is kept unchanged', () {
      const reply = 'Fajr padhne ke baad sukoon toh milta hi hai.';
      expect(dropRepeatedSentences(reply, earlier), reply);
    });

    test('short sentences and new sentences are never dropped', () {
      expect(dropRepeatedSentences('Achha. Theek hai.', ['Achha. Theek hai.']),
          'Achha. Theek hai.');
      expect(
        dropRepeatedSentences('Kal exam hai kya?', earlier),
        'Kal exam hai kya?',
      );
    });

    test('cleanReply applies it together with the other fixes', () {
      expect(
        cleanReply(
          userMessage: 'theek hoon',
          reply: 'Main bhi tumse baat karke bahut achhi feel karti hoon. '
              'Tum kya kar rahi ho?',
          gender: UserGender.male,
          previousReplies: earlier,
        ),
        'Tum kya kar rahe ho?',
      );
    });
  });
}
