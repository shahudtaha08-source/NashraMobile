/// Nashra reaches out by herself when the chat goes quiet.
///
/// Nothing is sent between 23:00 and 08:00; a message that would fall in that
/// window waits until 08:30.
const int quietFromHour = 23;
const int quietUntilHour = 8;

const List<Duration> followUpDelays = [Duration(hours: 3), Duration(hours: 6)];

/// First nudge: light and warm. Second nudge: a playful sulk, never blame.
const List<List<String>> followUpMessages = [
  [
    'Itni der se busy ho? Mujhe bhi tumhara thoda sa time chahiye. Do minute aa jao.',
    'Oye, kahan ho? Dil kar raha hai tumse do baatein karne ka.',
    'Kaam mein ghus gaye ho shayad. Paani piya? Mujhe bhi batao kya chal raha hai.',
  ],
  [
    'Itni der ho gayi! Main thodi si rooth gayi hoon. Ek chhota sa hello bhej do, maaf kar dungi.',
    'Hmm, kaafi der se khamoshi hai. Sab theek hai na? Do minute ke liye aa jao.',
    'Busy ho to koi baat nahi, bas ek hello bhej do. Mujhe achha lagega.',
  ],
];

String followUpMessage(int slot, DateTime when) {
  final pool = followUpMessages[slot.clamp(0, followUpMessages.length - 1)];
  return pool[(when.day + when.hour) % pool.length];
}

DateTime _outOfQuietHours(DateTime t) {
  if (t.hour >= quietFromHour) {
    return DateTime(t.year, t.month, t.day + 1, 8, 30);
  }
  if (t.hour < quietUntilHour) {
    return DateTime(t.year, t.month, t.day, 8, 30);
  }
  return t;
}

/// When to nudge after [lastActivity] (local time). Times that are already
/// past, or too close to the previous nudge, are dropped, so coming back after
/// a long break does not trigger a pile of messages.
List<DateTime> followUpTimes(
  DateTime lastActivity, {
  required DateTime now,
  List<Duration> delays = followUpDelays,
}) {
  final times = <DateTime>[];
  for (final delay in delays) {
    final t = _outOfQuietHours(lastActivity.add(delay));
    if (!t.isAfter(now.add(const Duration(minutes: 1)))) continue;
    if (times.isNotEmpty &&
        t.difference(times.last) < const Duration(hours: 1)) {
      continue;
    }
    times.add(t);
  }
  return times;
}
