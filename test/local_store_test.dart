import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cam_nang_cham_vo_yeu/core/backup_share.dart';
import 'package:cam_nang_cham_vo_yeu/core/couple_question.dart';
import 'package:cam_nang_cham_vo_yeu/core/local_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('personal period notes stay private and survive backup restore',
      () async {
    final store = LocalStore();
    await store.initialize();
    await store.savePersonalPeriodNotes(' Đau lưng ', ' Chườm ấm ');
    final backup = await store.exportData();
    await store.savePersonalPeriodNotes('', '');
    await store.importData(backup);
    expect(store.personalPeriodSymptoms, 'Đau lưng');
    expect(store.personalPeriodCare, 'Chườm ấm');
    expect(store.cycles, isEmpty);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('backup name identifies CNCV, local export time, and app version', () {
    final exportedAt = DateTime(2026, 12, 12, 9, 4, 7);
    expect(backupFileName(exportedAt, '1.0.22'),
        'CNCV-sao-luu-2026-12-12_09-04-07-v1.0.22.json');
    expect(backupFileName(exportedAt.toUtc(), null),
        'CNCV-sao-luu-2026-12-12_09-04-07.json');
  });

  test('couple questions preserve long Unicode text in storage and backups',
      () async {
    final store = LocalStore();
    await store.initialize();
    final longAnswer =
        List.filled(1800, '  💗 👩‍❤️‍👨 Ở đây cùng em.\n').join();
    final question = CoupleQuestion(
      id: 'question',
      author: QuestionPartner.em,
      prompt: '  Em hỏi 💭\nDòng thứ hai',
      hisAnswer: longAnswer,
      herAnswer: '❤️',
    );
    await store.saveCoupleQuestion(question);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('coupleQuestions.v1'), startsWith('enc1:'));
    final reopened = LocalStore();
    await reopened.initialize();
    expect(reopened.coupleQuestions.single.toJson(), question.toJson());

    final backup = await reopened.exportData();
    await reopened.deleteCoupleQuestion(question.id);
    expect(reopened.coupleQuestions, isEmpty);
    await reopened.importData(backup);
    expect(reopened.coupleQuestions.single.toJson(), question.toJson());

    await reopened.importData(backup..remove('coupleQuestions'));
    expect(reopened.coupleQuestions, isEmpty);
    await reopened.saveCoupleQuestion(question);
    await reopened.clearAll();
    expect(reopened.coupleQuestions, isEmpty);
    expect(prefs.getString('coupleQuestions.v1'), isNull);
  });

  test('encrypts personal data and restores it after initialization', () async {
    final store = LocalStore();
    await store.initialize();
    await store.saveNickname('MÃ¢y');
    await store.saveCycle(DateTime(2026, 11, 10), 30);
    await store.saveEntry(const NoteEntry(
        id: '1', title: 'Phá»Ÿ', category: 'MÃ³n Äƒn', note: 'Ãt hÃ nh'));
    await store.savePlanner(PlannerEntry(
        id: '2',
        kind: 'Ká»· niá»‡m',
        title: 'NgÃ y cÆ°á»›i',
        date: DateTime(2027, 3, 1)));

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('notes.v1'), startsWith('enc1:'));
    expect(prefs.getString('planner.v1'), startsWith('enc1:'));
    expect(prefs.getString('cycles.v1'), startsWith('enc1:'));
    expect(prefs.getString('cycle.start.v1'), isNull);

    final reopened = LocalStore();
    await reopened.initialize();
    expect(reopened.nickname, 'MÃ¢y');
    expect(reopened.cycleLength, 30);
    expect(reopened.notes.single.note, 'Ãt hÃ nh');
    expect(reopened.planner.single.title, 'NgÃ y cÆ°á»›i');
    expect(reopened.cycles.single.start, DateTime(2026, 11, 10));

    expect(reopened.nextCycleDate, isNotNull);
    final today =
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    expect(reopened.nextCycleDate!.isBefore(today), isFalse);
    expect(reopened.daysUntilNextCycle, greaterThanOrEqualTo(0));
  });

  test('exports a backup and restores notes and planner records', () async {
    final store = LocalStore();
    await store.initialize();
    await store.saveEntry(
        const NoteEntry(id: 'n', title: 'TrÃ  Ä‘Ã o', category: 'MÃ³n Äƒn'));
    await store.savePlanner(const PlannerEntry(
        id: 'p', kind: 'Viá»‡c chÄƒm sÃ³c', title: 'Mua hoa'));
    await store.saveNotificationGroup('anniversary', true);
    await store.saveNotificationGroup('task', true);
    await store.saveReminderHour(9);
    final backup = await store.exportData(appVersion: '1.0.22');
    expect(backup['appVersion'], '1.0.22');
    expect(DateTime.tryParse(backup['exportedAt'] as String), isNotNull);

    await store.clearAll();
    await store.initialize();
    await store.importData(backup);
    expect(store.notes.single.title, 'TrÃ  Ä‘Ã o');
    expect(store.planner.single.title, 'Mua hoa');
    expect(store.notificationEnabled('anniversary'), isTrue);
    expect(store.notificationEnabled('task'), isTrue);
    expect(store.reminderHour, 9);
  });

  test('averageCycleLength averages recent gaps and falls back', () async {
    final store = LocalStore();
    await store.initialize();
    expect(store.averageCycleLength, 28, reason: 'ChÆ°a Ä‘á»§ 2 ká»³.');

    await store.saveCycle(DateTime(2026, 9, 1), 28);
    await store.saveCycleLog(CycleLog(id: 'b', start: DateTime(2026, 9, 29)));
    await store.saveCycleLog(CycleLog(id: 'c', start: DateTime(2026, 10, 28)));
    expect(store.averageCycleLength, 29);
    expect(store.cycleLength, 28,
        reason: 'GiÃ¡ trá»‹ cÃ i Ä‘áº·t khÃ´ng bá»‹ ghi Ä‘Ã¨.');
  });

  test('nextCycleDate uses the averaged length and stays in the future',
      () async {
    final store = LocalStore();
    await store.initialize();
    expect(store.nextCycleDate, isNull);
    expect(store.daysUntilNextCycle, isNull);

    await store.saveCycle(DateTime(2025, 12, 31), 30);
    await store.saveCycleLog(CycleLog(id: 'b', start: DateTime(2026, 1, 31)));
    final length = store.averageCycleLength;
    expect(length, 31);

    final today = DateTime.now();
    final boundary = DateTime(today.year, today.month, today.day);
    var expected = DateTime(2026, 3, 3);
    while (expected.isBefore(boundary)) {
      expected = DateTime(expected.year, expected.month, expected.day + length);
    }
    expect(store.nextCycleDate, expected);
    expect(store.daysUntilNextCycle, greaterThanOrEqualTo(0));
  });

  test('fertileWindow is two days around next cycle minus 14', () async {
    final store = LocalStore();
    await store.initialize();
    await store.saveCycle(DateTime(2026, 1, 1), 28);
    final next = store.nextCycleDate!;
    final fertile = store.fertileWindow;
    expect(fertile, isNotNull);
    expect(fertile!.start, next.subtract(const Duration(days: 16)));
    expect(fertile.end, next.subtract(const Duration(days: 12)));
    expect(store.predictedOvulation, next.subtract(const Duration(days: 14)));
  });

  test('planner entries keep showContent with backward-compatible default', () {
    final legacy = PlannerEntry.fromJson(<String, dynamic>{
      'id': 'p',
      'kind': 'Ká»· niá»‡m',
      'title': 'NgÃ y cÆ°á»›i'
    });
    expect(legacy.showContent, isTrue);
    expect(legacy.toJson()['showContent'], isTrue);
    expect(legacy.copyWith(showContent: false).showContent, isFalse);
  });

  test('saveEntry records updatedAt and keeps it in the backup', () async {
    final store = LocalStore();
    await store.initialize();
    await store.saveEntry(
        const NoteEntry(id: 'n', title: 'Phá»Ÿ', category: 'MÃ³n Äƒn'));
    final saved = store.notes.single;
    expect(saved.updatedAt, isNotNull);
    expect(DateTime.tryParse(saved.updatedAt!), isNotNull);

    final backup = await store.exportData();
    final noteJson = (backup['notes'] as List).single as Map;
    expect(noteJson['updatedAt'], saved.updatedAt);
  });

  test('theme mode stays in backup and rejects invalid values', () async {
    final store = LocalStore();
    await store.initialize();
    expect(store.themeModeSetting, 'light');
    await store.saveThemeMode('dark');
    expect(store.themeModeSetting, 'dark');

    final backup = await store.exportData();
    expect((backup['settings'] as Map)['themeMode'], 'dark');

    await store.clearAll();
    await store.initialize();
    await store.importData(backup);
    expect(store.themeModeSetting, 'dark');

    final invalid = LocalStore();
    await invalid.initialize();
    await invalid.saveThemeMode('khong-hop-le');
    expect(invalid.themeModeSetting, 'light');
    await invalid.saveThemeMode('system');
    expect(invalid.themeModeSetting, 'light');
  });

  test('outing stops use the same saved order for display and sharing',
      () async {
    final store = LocalStore();
    await store.initialize();
    await store.saveOutingStop(const OutingStop(
        id: '1', tripId: 'trip', timeRange: '18h-20h', place: 'Buffet'));
    await store.saveOutingStop(const OutingStop(
        id: '2',
        tripId: 'trip',
        timeRange: '16h30-16h45',
        place: 'Trường Báo'));
    await store.reorderOutingStops('trip', ['2', '1']);
    expect(store.orderedOutingStops('trip').map((stop) => stop.id).toList(),
        ['2', '1']);
  });
}
