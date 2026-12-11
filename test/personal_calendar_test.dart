import 'package:cam_nang_cham_vo_yeu/core/local_store.dart';
import 'package:cam_nang_cham_vo_yeu/features/calendar/calendar_entries.dart';
import 'package:cam_nang_cham_vo_yeu/features/calendar/personal_calendar_page.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  test(
      'a calendar day combines all four kinds and retains a trip date in backup',
      () async {
    final store = LocalStore();
    await store.initialize();
    final day = DateTime(2026, 12, 14);
    await store.savePlanner(PlannerEntry(
        id: 'appointment',
        kind: 'Lịch hẹn',
        title: 'Hẹn',
        date: DateTime(2026, 12, 7),
        repeat: 'weekly'));
    await store.saveAlarm(
        const AlarmEntry(id: 'alarm', hour: 7, minute: 0, mode: 'daily'));
    await store
        .saveOutingTrip(OutingTrip(id: 'trip', name: 'Đi chơi', date: day));
    await store
        .saveOutingTrip(const OutingTrip(id: 'old', name: 'Chưa có ngày'));
    await store.saveCycleLog(CycleLog(
        id: 'period',
        start: DateTime(2026, 12, 13),
        end: DateTime(2026, 12, 15)));

    final restored = LocalStore();
    await restored.initialize();
    await restored.importData(await store.exportData());
    final items = calendarEntriesForDay(restored, day, day);

    expect(
        items.map((item) => item.kind), unorderedEquals(CalendarKind.values));
    expect(items.singleWhere((item) => item.kind == CalendarKind.outing).item,
        isA<OutingTrip>().having((trip) => trip.date, 'date', day));
    expect(
        calendarEntriesForDay(restored, DateTime(2026, 12, 16), day)
            .map((item) => item.kind),
        [CalendarKind.alarm]);
  });

  testWidgets('a calendar appointment saves the selected day', (tester) async {
    await tester.binding.setSurfaceSize(const Size(440, 840));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = LocalStore();
    await store.initialize();
    await tester
        .pumpWidget(MaterialApp(home: PersonalCalendarPage(store: store)));
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, today.day == 14 ? 15 : 14);
    await tester.tap(find.text('${day.day}'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thêm lịch'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lịch hẹn').hitTestable().last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Lịch hẹn thử');
    await tester.ensureVisible(find.text('Lưu'));
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(store.planner.single.date, day);
    expect(find.text('Lịch hẹn thử'), findsOneWidget);
  });
}
