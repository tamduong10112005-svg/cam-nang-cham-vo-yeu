import 'package:material_ui/material_ui.dart';

import '../../core/local_store.dart';
import '../cycle/cycle_page.dart';
import '../outings/outings_page.dart';
import '../reminders/alarm_view.dart';
import '../reminders/reminders_page.dart';
import 'personal_calendar_page.dart';

enum CalendarSection {
  month('Lịch cá nhân', Icons.calendar_month_outlined),
  alarms('Báo thức', Icons.alarm_outlined),
  outings('Đi chơi', Icons.map_outlined),
  cycle('Chu kỳ', Icons.favorite_outline),
  reminders('Nhắc nhở', Icons.notifications_outlined);

  const CalendarSection(this.label, this.icon);
  final String label;
  final IconData icon;
}

class CalendarHub extends StatelessWidget {
  const CalendarHub({
    super.key,
    required this.store,
    required this.section,
    required this.onOpen,
    required this.reminderKind,
  });

  final LocalStore store;
  final CalendarSection section;
  final ValueChanged<CalendarSection> onOpen;
  final String reminderKind;

  @override
  Widget build(BuildContext context) => IndexedStack(
        index: section == CalendarSection.month ? 0 : 1,
        children: [
          PersonalCalendarPage(
            store: store,
            shortcuts: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final destination in CalendarSection.values.skip(1))
                  OutlinedButton.icon(
                    onPressed: () => onOpen(destination),
                    icon: Icon(destination.icon, size: 18),
                    label: Text(destination.label),
                  ),
              ],
            ),
          ),
          if (section != CalendarSection.month)
            Scaffold(
              appBar: AppBar(
                leading: BackButton(
                  onPressed: () => onOpen(CalendarSection.month),
                ),
                title: Text(section.label),
              ),
              floatingActionButton: section == CalendarSection.alarms
                  ? AnimatedBuilder(
                      animation: store,
                      builder: (context, _) => store.alarms.isEmpty
                          ? const SizedBox.shrink()
                          : FloatingActionButton.extended(
                              onPressed: () => openAlarmEditor(context, store),
                              icon: const Icon(Icons.add),
                              label: const Text('Thêm báo thức'),
                            ),
                    )
                  : null,
              body: switch (section) {
                CalendarSection.alarms => AnimatedBuilder(
                    animation: store,
                    builder: (context, _) => ListView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
                      children: [AlarmListSection(store: store)],
                    ),
                  ),
                CalendarSection.outings => OutingsPage(store: store),
                CalendarSection.cycle => CyclePage(store: store),
                CalendarSection.reminders => RemindersPage(
                    key: ValueKey(reminderKind),
                    store: store,
                    initialKind: reminderKind,
                  ),
                CalendarSection.month => const SizedBox.shrink(),
              },
            ),
        ],
      );
}
