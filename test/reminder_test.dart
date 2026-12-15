import 'package:flutter_test/flutter_test.dart';
import 'package:cam_nang_cham_vo_yeu/core/notification_service.dart';

void main() {
  test('annual reminders use this year and roll each offset independently', () {
    final now = DateTime(2026, 12, 15);
    final event = DateTime(2020, 12, 20, 8, 15);
    expect(nextReminder(event, now, 'yearly'), DateTime(2026, 12, 20, 8, 15));
    expect(nextReminder(event, now, 'yearly', daysBefore: 7),
        DateTime(2027, 12, 13, 8, 15));
    expect(nextReminder(event, now, 'yearly', daysBefore: 3),
        DateTime(2026, 12, 17, 8, 15));
  });
  test('repeat cannot start early', () {
    final first = DateTime(2028, 2, 29, 9, 15);
    for (final repeat in ['daily', 'weekly', 'monthly', 'yearly']) {
      expect(nextReminder(first, DateTime(2026, 12, 15), repeat), first);
    }
  });
  test('skip unavailable calendar days without changing the date', () {
    for (final day in [29, 30, 31]) {
      expect(
          nextReminder(DateTime(2026, 1, day), DateTime(2026, 2, 1), 'monthly'),
          DateTime(2026, 3, day));
    }
    expect(nextReminder(DateTime(2024, 2, 29), DateTime(2026, 2, 1), 'yearly'),
        DateTime(2028, 2, 29));
  });
}
