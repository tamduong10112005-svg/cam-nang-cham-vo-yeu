import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cam_nang_cham_vo_yeu/app.dart';
import 'package:cam_nang_cham_vo_yeu/core/alarm_service.dart';
import 'package:cam_nang_cham_vo_yeu/core/local_store.dart';
import 'package:cam_nang_cham_vo_yeu/features/calendar/personal_calendar_page.dart';
import 'package:cam_nang_cham_vo_yeu/features/cycle/cycle_page.dart';
import 'package:cam_nang_cham_vo_yeu/features/home/home_page.dart';
import 'package:cam_nang_cham_vo_yeu/features/outings/outings_page.dart';
import 'package:cam_nang_cham_vo_yeu/features/profile/profile_page.dart';
import 'package:cam_nang_cham_vo_yeu/features/reminders/alarm_view.dart';
import 'package:cam_nang_cham_vo_yeu/features/reminders/reminders_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('a deliberate swipe up stops only this ring', (tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final store = LocalStore();
    await store.initialize();
    const alarm = AlarmEntry(id: 'daily', hour: 7, minute: 0);
    await store.saveAlarm(alarm);
    final service = AlarmService.instance;
    addTearDown(service.stopPreview);
    service.ringing.value = alarm;
    await tester.pumpWidget(LoveCareApp(store: store));
    final hint = find.text('↑  Vuốt lên để tắt báo thức');
    expect(hint, findsOneWidget);
    await tester.drag(hint, const Offset(140, -10));
    await tester.pump();
    expect(service.ringing.value, alarm);
    await tester.drag(hint, const Offset(0, -160));
    await tester.pump();
    expect(hint, findsNothing);
    expect(service.ringing.value, isNull);
    expect(store.alarms.single.enabled, isTrue);
  });
  testWidgets('shows the four main tabs and opens management from the calendar',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(440, 840));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final store = LocalStore();
    await store.initialize();
    await tester.pumpWidget(LoveCareApp(store: store));
    final navigationBar =
        tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(
        navigationBar.destinations
            .cast<NavigationDestination>()
            .map((destination) => destination.label),
        ['Trang chủ', 'Lịch', 'Sổ tay', 'Hồ sơ']);
    expect(find.text('Hôm nay yêu nàng nhé'), findsOneWidget);

    await tester.tap(find.text('Lịch'));
    await tester.pumpAndSettle();
    final today = DateTime.now();
    final selectedDay = today.day == 14 ? 15 : 14;
    await tester.tap(find.text('$selectedDay'));
    await tester.pumpAndSettle();
    final dateLabel = '$selectedDay/${today.month}/${today.year}';
    expect(find.text(dateLabel), findsOneWidget);

    for (final (label, page) in [
      ('Báo thức', AlarmListSection),
      ('Đi chơi', OutingsPage),
      ('Chu kỳ', CyclePage),
      ('Nhắc nhở', RemindersPage),
    ]) {
      await tester.tap(find.ancestor(
          of: find.text(label),
          matching:
              find.byWidgetPredicate((widget) => widget is OutlinedButton)));
      await tester.pumpAndSettle();
      expect(find.byType(page), findsOneWidget);
      if (page == RemindersPage) {
        final health = find.widgetWithText(ChoiceChip, 'Sức khỏe');
        await tester.tap(health);
        await tester.pumpAndSettle();
        expect(tester.widget<ChoiceChip>(health).selected, isTrue);
        await tester.binding.handlePopRoute();
      } else {
        await tester.tap(find.byType(BackButton));
      }
      await tester.pumpAndSettle();
      expect(find.byType(PersonalCalendarPage), findsOneWidget);
      expect(find.text(dateLabel), findsOneWidget);
    }
    final tasks = find.text('Việc cần làm hôm nay');
    final taskFilter = find.widgetWithText(ChoiceChip, 'Việc cần làm');
    final healthFilter = find.widgetWithText(ChoiceChip, 'Sức khỏe');
    for (var visit = 0; visit < 2; visit++) {
      await tester.tap(find.text('Trang chủ'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(tasks, 150,
          scrollable: find.descendant(
              of: find.byType(HomePage), matching: find.byType(Scrollable)));
      await tester.tap(tasks);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(taskFilter).selected, isTrue);
      await tester.tap(healthFilter);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('theme can be changed inside the app', (tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final store = LocalStore();
    await store.initialize();
    await tester.pumpWidget(LoveCareApp(store: store));
    expect(Theme.of(tester.element(find.byType(NavigationBar))).brightness,
        Brightness.light);

    await tester.tap(find.text('Hồ sơ'));
    await tester.pumpAndSettle();
    final profileList = find.descendant(
        of: find.byType(ProfilePage), matching: find.byType(ListView));
    await tester.drag(profileList, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chế độ sáng / tối').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tối – nền đen'));
    await tester.pumpAndSettle();

    expect(store.themeModeSetting, 'dark');
    expect(Theme.of(tester.element(find.byType(NavigationBar))).brightness,
        Brightness.dark);
  });

  testWidgets('a bundled Vietnamese font can be selected and saved',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final store = LocalStore();
    await store.initialize();
    await tester.pumpWidget(LoveCareApp(store: store));

    await tester.tap(find.text('Hồ sơ'));
    await tester.pumpAndSettle();
    final fontTile = find.text('Màu chữ và phông chữ');
    await tester.scrollUntilVisible(fontTile, 180,
        scrollable: find.descendant(
            of: find.byType(ProfilePage), matching: find.byType(Scrollable)));
    await tester.tap(fontTile);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Coiny').last, 120,
        scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Coiny').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();

    expect(store.fontFamily, 'Coiny');
    final theme = Theme.of(tester.element(find.byType(NavigationBar)));
    expect(theme.textTheme.bodyMedium?.fontFamily, 'Coiny');
  });
}
