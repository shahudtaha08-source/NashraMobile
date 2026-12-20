import 'dart:async';

import 'profile_controller.dart';

abstract interface class ReminderScheduler {
  /// Asks for permission if needed and schedules a check-in at each of
  /// [minutes] (minutes after midnight). Returns false if the user refused.
  Future<bool> enable(List<int> minutes);

  Future<void> disable();
}

/// Keeps the scheduled notifications in step with the profile (switch + times).
class ReminderSync {
  ReminderSync({required this.profile, required this.scheduler});

  final ProfileController profile;
  final ReminderScheduler scheduler;
  String? _applied;

  /// Applies the saved setting once (this also re-anchors the times after an
  /// app update or a time zone change) and then follows later changes.
  Future<void> start() async {
    profile.addListener(_onChange);
    await _sync();
  }

  void dispose() => profile.removeListener(_onChange);

  void _onChange() => unawaited(_sync());

  Future<void> _sync() async {
    final p = profile.profile;
    final key = p.remindersEnabled ? 'on:${p.reminderMinutes.join(',')}' : 'off';
    if (key == _applied) return;
    _applied = key;
    if (p.remindersEnabled) {
      final granted = await scheduler.enable(p.reminderMinutes);
      if (!granted) {
        _applied = 'off';
        await profile.update(
          profile.profile.copyWith(remindersEnabled: false),
        );
      }
    } else {
      await scheduler.disable();
    }
  }
}
