import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cam_nang_cham_vo_yeu/app.dart';
import 'package:cam_nang_cham_vo_yeu/core/local_store.dart';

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
    await tester.tap(find.text('Chế độ sáng / tối'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tối – nền đen'));
    await tester.pumpAndSettle();

    expect(store.themeModeSetting, 'dark');
    expect(Theme.of(tester.element(find.byType(NavigationBar))).brightness,
        Brightness.dark);
  });
}
