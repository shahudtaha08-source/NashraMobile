import 'package:flutter_test/flutter_test.dart';
import 'package:meri_nashra/app/format/message_stamp.dart';

void main() {
  final now = DateTime(2026, 12, 13, 9, 0);

  test('shows day, month and 12-hour time', () {
    expect(formatMessageStamp(DateTime(2026, 12, 12, 22, 42), now: now),
        '12 Dec, 10:42 PM');
    expect(formatMessageStamp(DateTime(2026, 1, 5, 9, 7), now: now),
        '5 Jan, 9:07 AM');
  });

  test('midnight and noon read correctly', () {
    expect(formatMessageStamp(DateTime(2026, 12, 13, 0, 5), now: now),
        '13 Dec, 12:05 AM');
    expect(formatMessageStamp(DateTime(2026, 12, 13, 12, 0), now: now),
        '13 Dec, 12:00 PM');
  });

  test('the year is shown only for another year', () {
    expect(formatMessageStamp(DateTime(2025, 12, 31, 23, 59), now: now),
        '31 Dec 2025, 11:59 PM');
  });
}
