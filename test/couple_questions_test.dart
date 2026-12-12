import 'package:cam_nang_cham_vo_yeu/core/local_store.dart';
import 'package:cam_nang_cham_vo_yeu/features/notebook/notebook_page.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Notebook questions show the author first and track both answers',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(440, 840));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final store = LocalStore();
    await store.initialize();
    await tester.pumpWidget(MaterialApp(home: NotebookPage(store: store)));

    await tester.tap(find.text('Hỏi nhau'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thêm câu hỏi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Em'));
    await tester.enterText(
        find.byType(TextFormField), 'Mình đi đâu? 🗺️\nCuối tuần');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();

    expect(find.text('Em hỏi · Chờ anh và em trả lời'), findsOneWidget);
    await tester.tap(find.text('Mình đi đâu? 🗺️\nCuối tuần'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Em trả lời')).dy,
        lessThan(tester.getTopLeft(find.text('Anh trả lời')).dy));

    await tester.tap(find.text('Viết trả lời').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Em thích biển 🌊');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(find.text('Chờ anh trả lời'), findsOneWidget);

    await tester.tap(find.text('Viết trả lời'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Mình đi Đà Nẵng nhé ✨');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(find.text('Cả hai đã trả lời'), findsOneWidget);
    expect(store.coupleQuestions.single.herAnswer, 'Em thích biển 🌊');
    expect(store.coupleQuestions.single.hisAnswer, 'Mình đi Đà Nẵng nhé ✨');
  });
}
