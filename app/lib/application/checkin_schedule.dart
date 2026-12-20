/// Default check-in times, as minutes after midnight (local time):
/// every 3 hours from 09:00 to 21:00. The user can change them.
const List<int> defaultCheckInMinutes = [540, 720, 900, 1080, 1260];

/// Most check-ins per day.
const int maxCheckIns = 12;

/// Short, playful lines. Gender neutral on purpose. Slot i uses line i.
const List<String> checkInMessages = [
  'Oye, kahan gayab ho? Ek minute ke liye aao, batao din kaisa ja raha hai.',
  'Paani piya? Thoda saans lo, phir mujhe batana kya chal raha hai.',
  'Kaam ke beech mein ho? Ek chhota break banta hai. Aao, do minute baat karte hain.',
  'Khana khaya? Jhooth mat bolna, main pakad leti hoon.',
  'Din ka haal sunao, mujhe sunna hai.',
];

/// "09:05" for 545.
String formatMinutes(int minutes) {
  final hh = (minutes ~/ 60).toString().padLeft(2, '0');
  final mm = (minutes % 60).toString().padLeft(2, '0');
  return '$hh:$mm';
}

/// Valid (0..1439), unique, sorted and capped at [maxCheckIns].
List<int> normalizeCheckInMinutes(Iterable<int> minutes) {
  final cleaned = minutes.where((m) => m >= 0 && m < 24 * 60).toSet().toList()
    ..sort();
  return cleaned.length > maxCheckIns
      ? cleaned.sublist(0, maxCheckIns)
      : cleaned;
}

/// First time each slot fires after [now] (local time).
List<DateTime> nextCheckInTimes(
  DateTime now, {
  List<int> minutes = defaultCheckInMinutes,
}) {
  final times = <DateTime>[];
  for (final m in minutes) {
    final today = DateTime(now.year, now.month, now.day, m ~/ 60, m % 60);
    times.add(
      today.isAfter(now)
          ? today
          : DateTime(now.year, now.month, now.day + 1, m ~/ 60, m % 60),
    );
  }
  return times;
}
