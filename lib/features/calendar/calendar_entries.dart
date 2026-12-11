import '../../core/local_store.dart';

enum CalendarKind { alarm, appointment, outing, cycle }

typedef CalendarEntry = ({
  CalendarKind kind,
  Object? item,
  int? minutes,
});

/// Dữ liệu theo ngày được đọc từ các mục gốc, không lưu bản sao lịch.
List<CalendarEntry> calendarEntriesForDay(
    LocalStore store, DateTime day, DateTime today) {
  final date = DateTime(day.year, day.month, day.day);
  final startOfToday = DateTime(today.year, today.month, today.day);
  final items = <CalendarEntry>[];
  for (final entry in store.planner) {
    if (_plannerOccursOn(entry, date)) {
      items.add((
        kind: CalendarKind.appointment,
        item: entry,
        minutes: entry.kind == 'Lịch hẹn' && entry.reminderHour != null
            ? entry.reminderHour! * 60 + (entry.reminderMinute ?? 0)
            : null,
      ));
    }
  }
  for (final trip in store.outingTrips) {
    if (_sameDate(trip.date, date)) {
      items.add((kind: CalendarKind.outing, item: trip, minutes: null));
    }
  }
  for (final log in store.cycles) {
    final start = DateTime(log.start.year, log.start.month, log.start.day);
    final end = log.end ?? start;
    if (!date.isBefore(start) && (!date.isAfter(end) || _sameDate(end, date))) {
      items.add((kind: CalendarKind.cycle, item: log, minutes: null));
    }
  }
  if (_sameDate(store.nextCycleDate, date) &&
      !items.any((entry) => entry.kind == CalendarKind.cycle)) {
    items.add((kind: CalendarKind.cycle, item: null, minutes: null));
  }
  for (final alarm in store.alarms) {
    final occurs = alarm.mode == 'once'
        ? _sameDate(DateTime.tryParse(alarm.oneShotDate ?? ''), date)
        : alarm.enabled &&
            !date.isBefore(startOfToday) &&
            _sameDate(
                nextOccurrence(
                    alarm, date.subtract(const Duration(microseconds: 1))),
                date);
    if (occurs) {
      items.add((
        kind: CalendarKind.alarm,
        item: alarm,
        minutes: alarm.hour * 60 + alarm.minute
      ));
    }
  }
  return items..sort((a, b) => (a.minutes ?? -1).compareTo(b.minutes ?? -1));
}

bool _sameDate(DateTime? value, DateTime day) =>
    value != null &&
    value.year == day.year &&
    value.month == day.month &&
    value.day == day.day;

bool _plannerOccursOn(PlannerEntry entry, DateTime day) {
  final first = entry.date;
  if (first == null ||
      day.isBefore(DateTime(first.year, first.month, first.day))) {
    return false;
  }
  if (_sameDate(first, day)) return true;
  if (entry.done) return false;
  return switch (entry.repeat) {
    'daily' => true,
    'weekly' => first.weekday == day.weekday,
    'monthly' => first.day == day.day,
    'yearly' => first.month == day.month && first.day == day.day,
    _ => false,
  };
}
