import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<String?> writeSafetyBackup(String json) async {
  try {
    final root = await getApplicationDocumentsDirectory();
    final directory =
        Directory('${root.path}${Platform.pathSeparator}love_care_backup');
    await directory.create(recursive: true);
    final file = File(
        '${directory.path}${Platform.pathSeparator}safety_latest.json');
    await file.writeAsString(json, flush: true);
    return file.path;
  } catch (_) {
    return null;
  }
}
