import 'package:flutter_test/flutter_test.dart';
import 'package:meri_nashra/application/checkin_schedule.dart';

void main() {
  test('default check-ins are every 3 hours from 09:00 to 21:00', () {
    expect(defaultCheckInMinutes.map(formatMinutes), [
      '09:00',
      '12:00',
      '15:00',
      '18:00',
      '21:00',
    ]);
  });

  test('formatMinutes pads hours and minutes', () {
    expect(formatMinutes(0), '00:00');
    expect(formatMinutes(545), '09:05');
    expect(formatMinutes(1439), '23:59');
  });

  test('normalize keeps valid unique times, sorted and capped', () {
    expect(normalizeCheckInMinutes([720, 540, 540, -5, 2000]), [540, 720]);
    final many = List<int>.generate(30, (i) => i * 10);
    expect(normalizeCheckInMinutes(many).length, maxCheckIns);
  });

  test('slots already passed today move to tomorrow', () {
    final times = nextCheckInTimes(DateTime(2026, 1, 5, 10, 30));
    expect(times, [
      DateTime(2026, 1, 6, 9),
      DateTime(2026, 1, 5, 12),
      DateTime(2026, 1, 5, 15),
      DateTime(2026, 1, 5, 18),
      DateTime(2026, 1, 5, 21),
    ]);
  });

  test('custom times with minutes work, and exactly now counts as passed', () {
    final times = nextCheckInTimes(
      DateTime(2026, 1, 5, 21, 45),
      minutes: [8 * 60 + 30, 21 * 60 + 45, 23 * 60 + 10],
    );
    expect(times, [
      DateTime(2026, 1, 6, 8, 30),
      DateTime(2026, 1, 6, 21, 45),
      DateTime(2026, 1, 5, 23, 10),
    ]);
  });

  test('rolls over the end of the month', () {
    final times = nextCheckInTimes(DateTime(2026, 1, 31, 22));
    expect(times.every((t) => t.month == 2 && t.day == 1), isTrue);
  });

  test('there are messages to use', () {
    expect(checkInMessages, isNotEmpty);
    expect(checkInMessages.every((m) => m.trim().isNotEmpty), isTrue);
  });
}
