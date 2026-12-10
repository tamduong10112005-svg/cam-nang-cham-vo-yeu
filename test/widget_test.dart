import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cam_nang_cham_vo_yeu/app.dart';
import 'package:cam_nang_cham_vo_yeu/core/local_store.dart';
import 'package:cam_nang_cham_vo_yeu/features/profile/profile_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('shows the Vietnamese six-tab home shell', (tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final store = LocalStore();
    await store.initialize();
    await tester.pumpWidget(LoveCareApp(store: store));
    final navigationBar =
        tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(navigationBar.destinations, hasLength(6));
    expect(find.text('Hôm nay yêu nàng nhé'), findsOneWidget);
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
