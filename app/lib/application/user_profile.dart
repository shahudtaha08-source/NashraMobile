import 'checkin_schedule.dart';

enum UserGender { unspecified, male, female }

/// What the user told Nashra about themselves. Stays on the phone and is
/// turned into short "facts" that go into the system prompt at runtime.
class UserProfile {
  const UserProfile({
    this.name = '',
    this.gender = UserGender.unspecified,
    this.notes = '',
    this.useSampling = false,
    this.remindersEnabled = false,
    this.reminderMinutes = defaultCheckInMinutes,
    this.followUpsEnabled = false,
  });

  static const UserProfile empty = UserProfile();

  static const int maxNotes = 20;
  static const int maxNoteLength = 200;

  final String name;
  final UserGender gender;

  /// Free text, one fact per line (for example "Engineering student").
  final String notes;

  /// Experimental: random sampling for more varied answers (off by default).
  final bool useSampling;

  /// Check-in notifications through the day (off by default).
  final bool remindersEnabled;

  /// Check-in times as minutes after midnight, sorted.
  final List<int> reminderMinutes;

  /// Nashra messages first when the chat has been quiet for a few hours.
  final bool followUpsEnabled;

  UserProfile copyWith({
    String? name,
    UserGender? gender,
    String? notes,
    bool? useSampling,
    bool? remindersEnabled,
    List<int>? reminderMinutes,
    bool? followUpsEnabled,
  }) {
    return UserProfile(
      name: name ?? this.name,
      gender: gender ?? this.gender,
      notes: notes ?? this.notes,
      useSampling: useSampling ?? this.useSampling,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      reminderMinutes: reminderMinutes ?? this.reminderMinutes,
      followUpsEnabled: followUpsEnabled ?? this.followUpsEnabled,
    );
  }

  /// Short English statements for the system prompt. Empty when nothing is set.
  List<String> toFacts() {
    final facts = <String>[];

    final trimmedName = name.trim();
    if (trimmedName.isNotEmpty) facts.add('Name: $trimmedName');

    switch (gender) {
      case UserGender.male:
        facts.add(
          'The user is male. Use masculine forms when speaking to him '
          '(for example "kar rahe ho", "thak gaye").',
        );
      case UserGender.female:
        facts.add(
          'The user is female. Use feminine forms when speaking to her '
          '(for example "kar rahi ho", "thak gayi").',
        );
      case UserGender.unspecified:
        break;
    }

    for (final line in notes.split('\n').take(maxNotes)) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      facts.add(
        trimmed.length > maxNoteLength
            ? trimmed.substring(0, maxNoteLength)
            : trimmed,
      );
    }
    return facts;
  }
}
