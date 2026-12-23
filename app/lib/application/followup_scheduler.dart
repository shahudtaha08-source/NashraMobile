import 'dart:async';

import 'chat_controller.dart';
import 'followup_schedule.dart';
import 'profile_controller.dart';

abstract interface class FollowUpScheduler {
  /// Schedules one notification per time (replacing earlier ones). Returns
  /// false if the notification permission was refused.
  Future<bool> schedule(List<DateTime> times);

  Future<void> cancel();
}

/// Re-plans Nashra's "where are you?" notifications whenever the chat or the
/// setting changes: every new message restarts the quiet-time countdown.
class FollowUpSync {
  FollowUpSync({
    required this.chat,
    required this.profile,
    required this.scheduler,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ChatController chat;
  final ProfileController profile;
  final FollowUpScheduler scheduler;
  final DateTime Function() _clock;

  int _seenCount = -1;
  bool? _seenEnabled;

  void start() {
    chat.addListener(_onChange);
    profile.addListener(_onChange);
    _onChange();
  }

  void dispose() {
    chat.removeListener(_onChange);
    profile.removeListener(_onChange);
  }

  void _onChange() {
    final enabled = profile.profile.followUpsEnabled;
    final count = chat.history.length;
    if (enabled == _seenEnabled && count == _seenCount) return;
    _seenEnabled = enabled;
    _seenCount = count;
    unawaited(_refresh(enabled));
  }

  Future<void> _refresh(bool enabled) async {
    if (!enabled) {
      await scheduler.cancel();
      return;
    }
    final history = chat.history;
    final base =
        history.isEmpty ? _clock() : history.last.createdAtUtc.toLocal();
    final times = followUpTimes(base, now: _clock());
    if (times.isEmpty) {
      await scheduler.cancel();
      return;
    }
    final granted = await scheduler.schedule(times);
    if (!granted) {
      await profile.update(profile.profile.copyWith(followUpsEnabled: false));
    }
  }
}
