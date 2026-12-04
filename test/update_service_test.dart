import 'package:flutter_test/flutter_test.dart';
import 'package:cam_nang_cham_vo_yeu/core/app_update_service.dart';

void main() {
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
