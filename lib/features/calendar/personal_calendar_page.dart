import 'package:material_ui/material_ui.dart';

import '../../core/local_store.dart';
import '../../core/notification_service.dart';
import '../../shared/widgets.dart';
import '../cycle/cycle_page.dart';
import '../outings/outings_page.dart';
import '../reminders/alarm_view.dart';
import '../reminders/reminders_page.dart';
import 'calendar_entries.dart';

class PersonalCalendarPage extends StatefulWidget {
  const PersonalCalendarPage({super.key, required this.store, this.shortcuts});
  final LocalStore store;
  final Widget? shortcuts;

  @override
  State<PersonalCalendarPage> createState() => _PersonalCalendarPageState();
}

class _PersonalCalendarPageState extends State<PersonalCalendarPage> {
  late var _selected = DateUtils.dateOnly(DateTime.now());

  LocalStore get _store => widget.store;

  void _changeMonth(int offset) {
    setState(
        () => _selected = DateTime(_selected.year, _selected.month + offset));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Lịch cá nhân'),
          actions: [
            TextButton(
              onPressed: () => setState(
                  () => _selected = DateUtils.dateOnly(DateTime.now())),
              child: const Text('Hôm nay'),
            )
          ],
        ),
        body: AnimatedBuilder(
          animation: _store,
          builder: (context, _) {
            final today = DateUtils.dateOnly(DateTime.now());
            final month = DateTime(_selected.year, _selected.month);
            final days = DateUtils.getDaysInMonth(month.year, month.month);
            final leading = month.weekday - 1;
            final weeks = ((leading + days) / 7).ceil();
            final entries = [
              for (var day = 1; day <= days; day++)
                calendarEntriesForDay(
                    _store, DateTime(month.year, month.month, day), today),
            ];
            final selectedItems = entries[_selected.day - 1];
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                if (widget.shortcuts case final shortcuts?) ...[
                  shortcuts,
                  const SizedBox(height: 8),
                ],
                SoftCard(
                    child: Column(children: [
                  Row(children: [
                    IconButton(
                      tooltip: 'Tháng trước',
                      onPressed: month.isAfter(DateTime(2000))
                          ? () => _changeMonth(-1)
                          : null,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                        child: Text('Tháng ${month.month}/${month.year}',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium)),
                    IconButton(
                      tooltip: 'Tháng sau',
                      onPressed: month.isBefore(DateTime(2100, 12))
                          ? () => _changeMonth(1)
                          : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ]),
                  Row(children: [
                    for (final label in [
                      'T2',
                      'T3',
                      'T4',
                      'T5',
                      'T6',
                      'T7',
                      'CN'
                    ])
                      Expanded(child: Center(child: Text(label))),
                  ]),
                  const SizedBox(height: 4),
                  for (var week = 0; week < weeks; week++)
                    Row(children: [
                      for (var column = 0; column < 7; column++)
                        Expanded(
                            child: _dayCell(
                                context,
                                week * 7 + column - leading + 1,
                                entries,
                                today)),
                    ]),
                  const SizedBox(height: 8),
                  Wrap(spacing: 12, runSpacing: 4, children: [
                    for (final kind in CalendarKind.values)
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        _dot(kind),
                        const SizedBox(width: 4),
                        Text(_label(kind),
                            style: Theme.of(context).textTheme.labelSmall),
                      ]),
                  ]),
                ])),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                      child: Text(_dateLabel(_selected),
                          style: Theme.of(context).textTheme.titleMedium)),
                  FilledButton.icon(
                      onPressed: () => _add(today),
                      icon: const Icon(Icons.add),
                      label: const Text('Thêm lịch')),
                ]),
                if (selectedItems.isEmpty)
                  const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text('Chưa có mục nào trong ngày này.')),
                for (final entry in selectedItems) _agendaItem(entry),
                if (_store.outingTrips.any((trip) => trip.date == null))
                  const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text(
                          'Chuyến đi chưa có ngày có thể được gắn ngày ở mục Đi chơi.')),
              ],
            );
          },
        ),
      );

  Widget _dayCell(BuildContext context, int day,
      List<List<CalendarEntry>> entries, DateTime today) {
    if (day < 1 || day > entries.length) return const SizedBox(height: 48);
    final date = DateTime(_selected.year, _selected.month, day);
    final selected = date == _selected;
    final kinds = entries[day - 1].map((entry) => entry.kind).toSet();
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      label: '${_dateLabel(date)}, ${entries[day - 1].length} mục',
      excludeSemantics: true,
      button: true,
      onTap: () => setState(() => _selected = date),
      child: InkWell(
        onTap: () => setState(() => _selected = date),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: selected ? colors.primaryContainer : null,
            border: date == today ? Border.all(color: colors.primary) : null,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('$day',
                style: TextStyle(
                    color: selected ? colors.onPrimaryContainer : null)),
            const SizedBox(height: 2),
            SizedBox(
                height: 5,
                child:
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (final kind in kinds)
                    Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1),
                        child: _dot(kind)),
                ])),
          ]),
        ),
      ),
    );
  }

  Future<void> _add(DateTime today) async {
    final date = _selected;
    final kind = await showModalBottomSheet<CalendarKind>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(title: Text('Thêm lịch · ${_dateLabel(date)}')),
        for (final kind in CalendarKind.values)
          ListTile(
            leading: Icon(_icon(kind)),
            title: Text(_label(kind)),
            subtitle: switch (kind) {
              CalendarKind.cycle when date.isAfter(today) =>
                const Text('Chỉ ghi nhận ngày đã bắt đầu kỳ kinh'),
              CalendarKind.alarm when date.isBefore(today) =>
                const Text('Chọn hôm nay hoặc ngày sau'),
              _ => null,
            },
            enabled: switch (kind) {
              CalendarKind.cycle => !date.isAfter(today) && date.year >= 2010,
              CalendarKind.alarm =>
                !date.isBefore(today) && date.year <= today.year + 5,
              _ => true,
            },
            onTap: () => Navigator.pop(context, kind),
          ),
      ])),
    );
    if (!mounted || kind == null) return;
    switch (kind) {
      case CalendarKind.alarm:
        await openAlarmEditor(context, _store, initialDate: date);
      case CalendarKind.appointment:
        await openPlannerEditor(context, _store,
            kind: 'Lịch hẹn', initialDate: date);
      case CalendarKind.outing:
        await openOutingEditor(context, _store, initialDate: date);
      case CalendarKind.cycle:
        await openCycleEditor(context, _store, initialDate: date);
    }
  }

  Widget _agendaItem(CalendarEntry entry) {
    final data = entry.item;
    final title = switch (data) {
      AlarmEntry() => data.label.isEmpty ? 'Báo thức' : data.label,
      PlannerEntry() => data.title,
      OutingTrip() => data.name,
      CycleLog() => 'Kỳ kinh đã ghi nhận',
      _ => 'Kỳ kinh dự kiến · tham khảo',
    };
    final minutes = entry.minutes;
    final time = minutes == null
        ? ''
        : ' · ${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';
    final status = switch (data) {
      AlarmEntry() when !data.enabled => ' · Đã tắt',
      PlannerEntry() when data.done => ' · Đã xong',
      _ => '',
    };
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(_icon(entry.kind)),
      title: Text(title),
      subtitle: Text('${_label(entry.kind)}$time$status'),
      trailing: data is PlannerEntry && data.kind == 'Lịch hẹn'
          ? IconButton(
              tooltip: 'Xóa lịch hẹn',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _deleteAppointment(data),
            )
          : null,
      onTap: switch (data) {
        AlarmEntry() => () => openAlarmEditor(context, _store, alarm: data),
        PlannerEntry() => () =>
            openPlannerEditor(context, _store, kind: data.kind, entry: data),
        OutingTrip() => () => openOutingDetails(context, _store, data),
        CycleLog() => () => openCycleEditor(context, _store, old: data),
        _ => null,
      },
    );
  }

  Future<void> _deleteAppointment(PlannerEntry entry) async {
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa lịch hẹn?'),
        content: Text(entry.title),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Xóa')),
        ],
      ),
    );
    if (remove != true) return;
    await _store.deletePlanner(entry.id);
    if (entry.notification) {
      await NotificationService.instance.reschedule(_store);
    }
  }

  static String _dateLabel(DateTime date) =>
      '${date.day}/${date.month}/${date.year}';

  static Widget _dot(CalendarKind kind) => Container(
        width: 5,
        height: 5,
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: switch (kind) {
              CalendarKind.alarm => const Color(0xFFD87A24),
              CalendarKind.appointment => const Color(0xFF4288CB),
              CalendarKind.outing => const Color(0xFF459B71),
              CalendarKind.cycle => const Color(0xFFDB638A),
            }),
      );

  static String _label(CalendarKind kind) => switch (kind) {
        CalendarKind.alarm => 'Báo thức',
        CalendarKind.appointment => 'Lịch hẹn',
        CalendarKind.outing => 'Đi chơi',
        CalendarKind.cycle => 'Chu kỳ',
      };

  static IconData _icon(CalendarKind kind) => switch (kind) {
        CalendarKind.alarm => Icons.alarm_outlined,
        CalendarKind.appointment => Icons.event_outlined,
        CalendarKind.outing => Icons.map_outlined,
        CalendarKind.cycle => Icons.favorite_outline,
      };
}
