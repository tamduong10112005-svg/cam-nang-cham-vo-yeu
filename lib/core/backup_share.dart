import 'backup_share_io.dart'
    if (dart.library.js_interop) 'backup_share_web.dart' as platform;

String backupFileName(DateTime exportedAt, String? appVersion) {
  final date = exportedAt.toLocal().toIso8601String();
  final timestamp =
      '${date.substring(0, 10)}_${date.substring(11, 19).replaceAll(':', '-')}';
  final version = appVersion?.replaceAll(RegExp(r'[^0-9A-Za-z.+-]'), '-');
  final suffix = version == null || version.isEmpty ? '' : '-v$version';
  return 'CNCV-sao-luu-$timestamp$suffix.json';
}

Future<void> shareBackup(String name, List<int> bytes) =>
    platform.shareBackup(name, bytes);
