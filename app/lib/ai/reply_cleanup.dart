import '../application/user_profile.dart';

final RegExp _greeting = RegExp(r'sa+l+a+m|slm', caseSensitive: false);
final RegExp _leadingSalam = RegExp(
  r'^\s*(?:wa\s*)?(?:a?laikum|a?laykum|a?laikom|a?leikum)?\s*[au]?s+a+l+a+m[\s.,!]*',
  caseSensitive: false,
);

/// True if [text] contains a salam greeting ("Assalamalaikum", "Salam", ...).
bool looksLikeSalam(String text) => _greeting.hasMatch(text);

/// Removes a leading "Wa alaikum assalam"-style opening. Returns [text]
/// unchanged if nothing else would be left.
String stripLeadingSalam(String text) {
  final stripped = text.replaceFirst(_leadingSalam, '').trim();
  return stripped.isEmpty ? text : stripped;
}

const Map<String, String> _toMasculine = {
  'rahi': 'rahe',
  'gayi': 'gaye',
  'gai': 'gaye',
  'aayi': 'aaye',
  'ayi': 'aaye',
  'hui': 'hue',
  'kaisi': 'kaise',
};

const Map<String, String> _toFeminine = {
  'rahe': 'rahi',
  'gaye': 'gayi',
  'aaye': 'aayi',
  'hue': 'hui',
  'kaise': 'kaisi',
};

final RegExp _secondPersonMasculine =
    RegExp(r'\b(rahi|gayi|gai|aayi|ayi|hui|kaisi)\s+ho\b', caseSensitive: false);
final RegExp _secondPersonFeminine =
    RegExp(r'\b(rahe|gaye|aaye|hue|kaise)\s+ho\b', caseSensitive: false);

String _swap(String text, RegExp pattern, Map<String, String> map) {
  return text.replaceAllMapped(pattern, (m) {
    final word = m.group(1)!;
    var replacement = map[word.toLowerCase()]!;
    if (word[0] != word[0].toLowerCase()) {
      replacement = replacement[0].toUpperCase() + replacement.substring(1);
    }
    return '$replacement ho';
  });
}

/// Makes verbs that address the user ("... rahi ho") match the user's gender.
/// Only the second-person "... ho" forms are touched, never "... hoon".
String matchUserGender(String text, UserGender gender) {
  switch (gender) {
    case UserGender.male:
      return _swap(text, _secondPersonMasculine, _toMasculine);
    case UserGender.female:
      return _swap(text, _secondPersonFeminine, _toFeminine);
    case UserGender.unspecified:
      return text;
  }
}

/// Final safety net applied to every model reply before it is shown or saved.
///
/// * drops "Wa alaikum assalam" when the user did not greet with a salam
///   (the small model keeps opening with it);
/// * fixes the gender of verbs that address the user.
String cleanReply({
  required String userMessage,
  required String reply,
  UserGender gender = UserGender.unspecified,
}) {
  var text = reply.trim();
  if (!looksLikeSalam(userMessage)) {
    text = stripLeadingSalam(text);
  }
  return matchUserGender(text, gender).trim();
}
