import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cam_nang_cham_vo_yeu/core/app_update_service.dart';

void main() {
  group('APK transfer', () {
    const bytes = [1, 2, 3, 4, 5];
    late HttpServer server;
    late Directory directory;
    late File apk;
    late AppRelease release;

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      directory = await Directory.systemTemp.createTemp('app-update-test-');
      apk = File('${directory.path}${Platform.pathSeparator}app-release.apk');
      final url = 'http://127.0.0.1:${server.port}/app-release.apk';
      release = AppRelease(
        version: '1.0.20',
        downloadUrl: url,
        releaseNotes: '',
        releaseUrl: url,
        digest: sha256.convert(bytes).toString(),
        sizeBytes: bytes.length,
      );
    });

    tearDown(() async {
      await server.close(force: true);
      await directory.delete(recursive: true);
    });

    test(
        'reports the APK size and verifies contents before making it available',
        () async {
      server.listen((request) {
        request.response.add(bytes);
        unawaited(request.response.close());
      });
      final progress = <UpdateDownloadProgress>[];
      await AppUpdateService.downloadApk(release, apk,
          cancellation: UpdateDownloadCancellation(), onProgress: progress.add);

      expect(progress.first.stage, UpdateDownloadStage.downloading);
      expect(progress.first.total, bytes.length);
      expect(progress.last.stage, UpdateDownloadStage.verifying);
      expect(progress.last.received, bytes.length);
      expect(await apk.readAsBytes(), bytes);
      expect(await File('${apk.path}.part').exists(), isFalse);
    });

    test('a stalled HTTP transfer ends and removes the partial APK', () async {
      server.listen((request) async {
        request.response.bufferOutput = false;
        request.response.add(bytes.take(1).toList());
        await request.response.flush();
      });
      await expectLater(
          AppUpdateService.downloadApk(release, apk,
              cancellation: UpdateDownloadCancellation(),
              onProgress: (_) {},
              idleTimeout: const Duration(milliseconds: 150)),
          throwsA(isA<TimeoutException>()));
      expect(await apk.exists(), isFalse);
      expect(await File('${apk.path}.part').exists(), isFalse);
    });
  });

  group('AppUpdateService.isNewer', () {
    test('bản mới hơn về patch được coi là mới', () {
      expect(AppUpdateService.isNewer('1.0.12', '1.0.11'), isTrue);
    });

    test('bản mới hơn về minor được coi là mới', () {
      expect(AppUpdateService.isNewer('1.1.0', '1.0.9'), isTrue);
    });

    test('bản cũ hơn về major không được coi là mới', () {
      expect(AppUpdateService.isNewer('1.9.9', '2.0.0'), isFalse);
    });

    test('hai bản cùng ba số chính thì không phải mới hơn', () {
      expect(AppUpdateService.isNewer('1.0.12', '1.0.12'), isFalse);
    });

    test('hậu tố +build number không làm thay đổi thứ tự phiên bản', () {
      expect(AppUpdateService.isNewer('1.0.12+13', '1.0.12'), isFalse);
      expect(AppUpdateService.isNewer('1.0.13+1', '1.0.12+99'), isTrue);
    });

    test('chuỗi phiên bản không hợp lệ sẽ ném FormatException', () {
      expect(() => AppUpdateService.isNewer('khong-phai-ban', '1.0.0'),
          throwsFormatException);
      expect(() => AppUpdateService.isNewer('1.0', '1.0.0'),
          throwsFormatException);
    });
  });
}
