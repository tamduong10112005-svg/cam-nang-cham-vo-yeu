import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

/// Nhận diện phần mở rộng theo nội dung tệp để ảnh lưu đúng định dạng.
String imageExtensionFor(List<int> bytes) {
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4e &&
      bytes[3] == 0x47) {
    return 'png';
  }
  if (bytes.length >= 12 &&
      String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
      String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
    return 'webp';
  }
  if (bytes.length >= 3 &&
      bytes[0] == 0xff &&
      bytes[1] == 0xd8 &&
      bytes[2] == 0xff) {
    return 'jpg';
  }
  return 'bin';
}

Future<String> saveImage(List<int> bytes) async {
  final root = await getApplicationDocumentsDirectory();
  final dir =
      Directory('${root.path}${Platform.pathSeparator}love_care_photos');
  await dir.create(recursive: true);
  final extension = imageExtensionFor(bytes);
  final file = File(
      '${dir.path}${Platform.pathSeparator}image_${DateTime.now().microsecondsSinceEpoch}.$extension');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}

Future<void> deleteImage(String path) async {
  final root = await getApplicationDocumentsDirectory();
  final dir =
      Directory('${root.path}${Platform.pathSeparator}love_care_photos');
  // Ảnh cũ có đuôi .bin vẫn nằm trong thư mục này nên xóa được bình thường.
  if (!path.startsWith('${dir.path}${Platform.pathSeparator}')) return;
  final file = File(path);
  if (await file.exists()) await file.delete();
}

Future<List<int>?> readImage(String path) async {
  final file = File(path);
  if (!await file.exists()) return null;
  return file.readAsBytes();
}

bool imageExists(String path) => File(path).existsSync();

Widget imageWidget(String path,
        {double? width,
        double? height,
        BoxFit fit = BoxFit.cover,
        ImageErrorWidgetBuilder? errorBuilder}) =>
    Image.file(File(path),
        width: width, height: height, fit: fit, errorBuilder: errorBuilder);
