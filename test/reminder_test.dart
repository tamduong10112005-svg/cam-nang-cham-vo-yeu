import 'package:flutter_test/flutter_test.dart';
import 'package:cam_nang_cham_vo_yeu/core/advance.dart';
import 'package:cam_nang_cham_vo_yeu/core/local_store.dart';
import 'package:cam_nang_cham_vo_yeu/core/notification_service.dart';

void main() {
  test(
      'November appointment keeps an absolute notice, a 30 minute notice and the due time',
      () {
    final start = DateTime(2027, 11, 10, 7);
    final early = DateTime(2027, 11, 8, 9, 15);
    final entry = PlannerEntry(
        id: 'p',
        kind: 'Lịch hẹn',
        title: 'Hẹn',
        date: start,
        earlyAt: early,
        leadMinutes: 30);
    final saved =
        PlannerEntry.fromJson(entry.copyWith(notification: true).toJson());
    final leads = [...leadTimes(saved, start), 0];
    final now = DateTime(2026, 12, 15);
    expect(leads.map((lead) => nextStage(start, now, 'none', lead)!.when),
        [early, DateTime(2027, 11, 10, 6, 30), start]);
    for (final lead in leads) {
      expect(
          nextStage(start, early, 'none', lead,
              skip: start.millisecondsSinceEpoch),
          isNull);
      expect(
          nextStage(start, early, 'yearly', lead,
                  skip: start.millisecondsSinceEpoch)!
              .due,
          DateTime(2028, 11, 10, 7));
    }
  });
  test('skip only the next weekday, retain 6 am advance for later 7 am alarms',
      () {
    const a = AlarmEntry(
        id: 'weekday', hour: 7, minute: 0, mode: 'weekdays', weekdays: [1, 3]);
    final monday = DateTime(2027, 11, 8, 7);
    final now = DateTime(2027, 11, 7, 20);
    expect(
        Advance.nextAlarm(a, now)!.subtract(Duration(minutes: a.leadMinutes)),
        DateTime(2027, 11, 8, 6));
    Advance.skipped.value = {'a:weekday': monday.millisecondsSinceEpoch};
    addTearDown(() => Advance.skipped.value = {});
    expect(Advance.nextAlarm(a, now), DateTime(2027, 11, 10, 7));
    expect(
        Advance.nextAlarm(a.copyWith(hour: 8), now), DateTime(2027, 11, 8, 8));
  });
  test('deduplicate a custom alert coinciding with the short lead', () {
    final event = DateTime(2027, 1, 1, 0, 15);
    final e = PlannerEntry(
        id: '1',
        kind: 'Lịch hẹn',
        title: 'Test',
        earlyAt: DateTime(2026, 12, 31, 23, 45),
        leadMinutes: 30);
    expect(leadTimes(e, event), [30]);
  });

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
