import 'safety_backup_io.dart'
    if (dart.library.js_interop) 'safety_backup_web.dart' as platform;

/// Lưu bản sao lưu tạm vào vùng riêng của ứng dụng trước khi ghi đè dữ liệu.
///
/// Trả về đường dẫn tệp, hoặc `null` khi nền tảng không ghi tệp được (web).
Future<String?> writeSafetyBackup(String json) =>
    platform.writeSafetyBackup(json);
