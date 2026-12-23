import 'package:flutter_test/flutter_test.dart';
import 'package:meri_nashra/application/followup_schedule.dart';

void main() {
  test('nudges come 3 and 6 hours after the last message', () {
    final times = followUpTimes(
      DateTime(2026, 1, 5, 10, 0),
      now: DateTime(2026, 1, 5, 10, 5),
    );
    expect(times, [DateTime(2026, 1, 5, 13, 0), DateTime(2026, 1, 5, 16, 0)]);
  });

  test('a nudge that falls in the night waits until 08:30', () {
    final times = followUpTimes(
      DateTime(2026, 1, 5, 19, 0),
      now: DateTime(2026, 1, 5, 19, 5),
    );
    expect(times, [DateTime(2026, 1, 5, 22, 0), DateTime(2026, 1, 6, 8, 30)]);
  });

  test('two nudges that land on the same morning become one', () {
    final late = followUpTimes(
      DateTime(2026, 1, 5, 21, 0),
      now: DateTime(2026, 1, 5, 21, 5),
    );
    expect(late, [DateTime(2026, 1, 6, 8, 30)]);

    final edge = followUpTimes(
      DateTime(2026, 1, 5, 20, 30),
      now: DateTime(2026, 1, 5, 20, 35),
    );
    expect(edge, [DateTime(2026, 1, 6, 8, 30)]);
  });

  test('nothing is planned when the last message is old', () {
    final times = followUpTimes(
      DateTime(2026, 1, 5, 8, 0),
      now: DateTime(2026, 1, 5, 20, 0),
    );
    expect(times, isEmpty);
  });

  test('every slot has messages and out-of-range slots are safe', () {
    for (final pool in followUpMessages) {
      expect(pool, isNotEmpty);
      expect(pool.every((m) => m.trim().isNotEmpty), isTrue);
    }
    final when = DateTime(2026, 1, 5, 13);
    expect(followUpMessage(0, when), isIn(followUpMessages[0]));
    expect(followUpMessage(1, when), isIn(followUpMessages[1]));
    expect(followUpMessage(9, when), isIn(followUpMessages.last));
    expect(followUpMessage(-1, when), isIn(followUpMessages.first));
  });
}
