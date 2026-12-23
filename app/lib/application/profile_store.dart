import 'package:shared_preferences/shared_preferences.dart';

import 'checkin_schedule.dart';
import 'user_profile.dart';

abstract interface class ProfileStore {
  Future<UserProfile> load();
  Future<void> save(UserProfile profile);
}

class SharedPreferencesProfileStore implements ProfileStore {
  static const _name = 'profile.name';
  static const _gender = 'profile.gender';
  static const _notes = 'profile.notes';
  static const _sampling = 'profile.sampling';
  static const _reminders = 'profile.reminders';
  static const _reminderMinutes = 'profile.reminder_minutes';
  static const _followUps = 'profile.followups';

  static List<int> _loadMinutes(List<String>? raw) {
    if (raw == null) return defaultCheckInMinutes;
    return normalizeCheckInMinutes(
      raw.map(int.tryParse).whereType<int>(),
    );
  }

  @override
  Future<UserProfile> load() async {
    final prefs = await SharedPreferences.getInstance();
    final gender = prefs.getString(_gender);
    return UserProfile(
      name: prefs.getString(_name) ?? '',
      gender: UserGender.values.firstWhere(
        (g) => g.name == gender,
        orElse: () => UserGender.unspecified,
      ),
      notes: prefs.getString(_notes) ?? '',
      useSampling: prefs.getBool(_sampling) ?? false,
      remindersEnabled: prefs.getBool(_reminders) ?? false,
      reminderMinutes: _loadMinutes(prefs.getStringList(_reminderMinutes)),
      followUpsEnabled: prefs.getBool(_followUps) ?? false,
    );
  }

  @override
  Future<void> save(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_name, profile.name);
    await prefs.setString(_gender, profile.gender.name);
    await prefs.setString(_notes, profile.notes);
    await prefs.setBool(_sampling, profile.useSampling);
    await prefs.setBool(_reminders, profile.remindersEnabled);
    await prefs.setBool(_followUps, profile.followUpsEnabled);
    await prefs.setStringList(
      _reminderMinutes,
      profile.reminderMinutes.map((m) => m.toString()).toList(),
    );
  }
}
