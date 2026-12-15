import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import 'package:cam_nang_cham_vo_yeu/core/local_store.dart';

class FailingStore extends InMemorySharedPreferencesStore {
  FailingStore() : super.empty();
  int failures = 0;
  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    if (failures > 0 && key.endsWith('planner.v1')) {
      failures--;
      return false;
    }
    return super.setValue(valueType, key, value);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('splitEncryptedPayload splits enc1 payloads and rejects malformed', () {
    expect(splitEncryptedPayload('du lieu thuong'), isEmpty);
    expect(splitEncryptedPayload('enc1:nonce:cipher:mac'),
        ['nonce', 'cipher', 'mac']);
    expect(() => splitEncryptedPayload('enc1:chi-co-hai:phan'),
        throwsFormatException);
  });

  test('corrupted encrypted list keeps stored bytes and reports failure',
      () async {
    SharedPreferences.setMockInitialValues({'notes.v1': 'enc1:broken'});
    final store = LocalStore();
    await store.initialize();
    expect(store.notes, isEmpty);
    expect(store.decodeFailures, contains('notes.v1'));

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('notes.v1'), 'enc1:broken',
        reason: 'Không được xóa trắng dữ liệu đã lưu khi giải mã lỗi.');
  });

  test('plain invalid JSON is reported instead of wiped', () async {
    SharedPreferences.setMockInitialValues({'planner.v1': 'not-json'});
    final store = LocalStore();
    await store.initialize();
    expect(store.decodeFailures, contains('planner.v1'));

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('planner.v1'), 'not-json');
  });

  test('clearAll rotates the encryption key and reloads empty', () async {
    const storage = FlutterSecureStorage();
    final store = LocalStore();
    await store.initialize();
    await store
        .saveEntry(const NoteEntry(id: 'n', title: 'Phở', category: 'Món ăn'));
    final before = await storage.read(key: 'loveCare.dataKey.v1');
    expect(before, isNotNull);

    await store.clearAll();
    final after = await storage.read(key: 'loveCare.dataKey.v1');
    expect(after, isNotNull);
    expect(after, isNot(before), reason: 'Khóa cũ phải bị hủy.');

    final reopened = LocalStore();
    await reopened.initialize();
    expect(reopened.notes, isEmpty);

    await reopened
        .saveEntry(const NoteEntry(id: 'm', title: 'Trà', category: 'Món ăn'));
    final again = LocalStore();
    await again.initialize();
    expect(again.notes.single.title, 'Trà');
  });

  for (final failures in [1, 2]) {
    test('restore recovers after $failures interrupted writes on disk',
        () async {
      final disk = FailingStore();
      SharedPreferencesStorePlatform.instance = disk;
      final store = LocalStore();
      await store.initialize();
      await store.saveEntry(
          const NoteEntry(id: 'old', title: 'Cũ', category: 'Món ăn'));
      await store.savePlanner(
          const PlannerEntry(id: 'old', kind: 'Kỷ niệm', title: 'Cũ'));
      await store.saveNickname('Tên cũ');
      final backup = await store.exportData();
      backup['notes'] = [];
      backup['planner'] = [];
      disk.failures = failures;
      await expectLater(store.importData(backup), throwsStateError);
      expect(store.notes.single.id, 'old');
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      expect(prefs.containsKey('restore.pending.v1'), failures == 2);
      final reopened = LocalStore();
      await reopened.initialize();
      expect(reopened.notes.single.id, 'old');
      expect(reopened.planner.single.id, 'old');
      expect(reopened.nickname, 'Tên cũ');
      expect(prefs.containsKey('restore.pending.v1'), false);
    });
  }

  test('invalid image in backup keeps old data intact', () async {
    final store = LocalStore();
    await store.initialize();
    await store
        .saveEntry(const NoteEntry(id: 'old', title: 'Cũ', category: 'Món ăn'));
    await store.savePlanner(
        const PlannerEntry(id: 'p', kind: 'Kỷ niệm', title: 'Ngày cưới'));

    final backup = Map<String, dynamic>.from(await store.exportData());
    final notes = (backup['notes'] as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
    notes.add({
      'id': 'new',
      'title': 'Mới',
      'category': 'Món ăn',
      'imageBytes': '%%%'
    });
    backup['notes'] = notes;

    await expectLater(store.importData(backup), throwsFormatException);
    expect(store.notes.single.title, 'Cũ');
    expect(store.planner.single.title, 'Ngày cưới');
  });

  test('rejects backups with the wrong format', () async {
    final store = LocalStore();
    await store.initialize();
    await expectLater(
        store.importData({'format': 'khong-dung'}), throwsFormatException);
  });
}
