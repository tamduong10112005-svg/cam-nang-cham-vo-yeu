import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

class AppRelease {
  const AppRelease({
    required this.version,
    required this.downloadUrl,
    required this.releaseNotes,
    required this.releaseUrl,
    required this.digest,
    this.sizeBytes,
  });

  final String version;
  final String downloadUrl;
  final String releaseNotes;
  final String releaseUrl;

  /// SHA-256 của tệp APK dạng hex (chữ thường), lấy từ trường `digest` GitHub.
  final String digest;
  final int? sizeBytes;
}

enum UpdateDownloadStage { connecting, downloading, verifying, installing }

class UpdateDownloadProgress {
  const UpdateDownloadProgress(this.stage, {this.received = 0, this.total});
  final UpdateDownloadStage stage;
  final int received;
  final int? total;

  double? get fraction =>
      total == null || total! <= 0 ? null : (received / total!).clamp(0.0, 1.0);
}

class UpdateDownloadCancelled implements Exception {
  const UpdateDownloadCancelled();
}

class UpdateDownloadCancellation {
  HttpClient? _client;
  bool _cancelled = false;

  void cancel() {
    _cancelled = true;
    _client?.close(force: true);
  }

  void _check() {
    if (_cancelled) throw const UpdateDownloadCancelled();
  }
}

class AppUpdateService {
  AppUpdateService._();

  static const _channel = MethodChannel('vn.camnangchamvoyeu/app_update');
  static const _repository = String.fromEnvironment('UPDATE_REPOSITORY');
  static const _apkName = 'app-release.apk';
  static const _maxApkSize = 250 * 1024 * 1024;
  static const _responseTimeout = Duration(seconds: 30);
  static const _transferIdleTimeout = Duration(seconds: 25);

  static bool get isConfigured =>
      RegExp(r'^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$').hasMatch(_repository);

  static Future<String> get currentVersion async {
    if (kIsWeb) {
      return const String.fromEnvironment('APP_VERSION', defaultValue: '0.0.0');
    }
    return await _channel.invokeMethod<String>('getVersionName') ?? '0.0.0';
  }

  static Future<bool> ensureInstallPermission() async =>
      await _channel.invokeMethod<bool>('ensureInstallPermission') ?? false;

  static Future<AppRelease?> checkForUpdate() async {
    if (!isConfigured) {
      throw const FormatException(
          'Chưa cấu hình kho GitHub cho bản phát hành.');
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);
    try {
      final uri = Uri.https(
        'api.github.com',
        '/repos/$_repository/releases/latest',
      );
      final request = await client.getUrl(uri).timeout(_responseTimeout);
      request.headers
        ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json')
        ..set(HttpHeaders.userAgentHeader, 'CamNangChamVoYeu-AppUpdater');
      final response = await request.close().timeout(_responseTimeout);
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException(
          'GitHub trả về mã ${response.statusCode}. Kho phát hành có thể chưa công khai hoặc chưa có bản Release.',
          uri: uri,
        );
      }

      final json = await response
          .transform(utf8.decoder)
          .join()
          .timeout(_responseTimeout);
      final payload = jsonDecode(json) as Map<String, dynamic>;
      final assets = payload['assets'] as List<dynamic>? ?? const [];
      final apk = assets.cast<Map<String, dynamic>?>().firstWhere(
            (asset) => asset?['name'] == _apkName,
            orElse: () => null,
          );
      if (apk == null) {
        throw const FormatException(
            'Bản GitHub Release mới nhất chưa có tệp APK chính thức.');
      }

      final tag = (payload['tag_name'] as String? ?? '').trim();
      final version = tag.startsWith('v') ? tag.substring(1) : tag;
      final downloadUrl = apk['browser_download_url'] as String? ?? '';
      final downloadUri = Uri.tryParse(downloadUrl);
      if (version.isEmpty ||
          downloadUri == null ||
          downloadUri.scheme != 'https' ||
          downloadUri.host != 'github.com') {
        throw const FormatException(
            'Thông tin bản cập nhật GitHub không hợp lệ.');
      }

      if (!isNewer(version, await currentVersion)) return null;

      // GitHub trả sẵn digest dạng "sha256:<hex>" cho từng asset.
      final digestMatch = RegExp(r'^sha256:([0-9a-fA-F]{64})$')
          .firstMatch((apk['digest'] as String? ?? '').trim());
      if (digestMatch == null) {
        throw const FormatException(
            'Bản phát hành thiếu mã kiểm tra SHA-256 nên không thể xác minh an toàn.');
      }

      return AppRelease(
        version: version,
        downloadUrl: downloadUrl,
        releaseNotes: (payload['body'] as String? ?? '').trim(),
        releaseUrl: payload['html_url'] as String? ?? downloadUrl,
        digest: digestMatch.group(1)!.toLowerCase(),
        sizeBytes: apk['size'] is int ? apk['size'] as int : null,
      );
    } finally {
      client.close(force: true);
    }
  }

  static Future<bool> downloadAndInstall(
    AppRelease release, {
    required void Function(UpdateDownloadProgress) onProgress,
    required UpdateDownloadCancellation cancellation,
  }) async {
    onProgress(const UpdateDownloadProgress(UpdateDownloadStage.connecting));
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}${Platform.pathSeparator}$_apkName');
    await downloadApk(release, file,
        onProgress: onProgress, cancellation: cancellation);
    try {
      cancellation._check();
      onProgress(const UpdateDownloadProgress(UpdateDownloadStage.installing));
      final started = await _channel.invokeMethod<bool>(
            'installApk',
            {'path': file.path},
          ) ??
          false;
      if (!started && await file.exists()) await file.delete();
      return started;
    } catch (_) {
      if (await file.exists()) await file.delete();
      rethrow;
    }
  }

  /// Lưu file tạm và chỉ đổi tên thành APK sau khi kiểm tra đủ byte và SHA-256.
  static Future<void> downloadApk(
    AppRelease release,
    File file, {
    required void Function(UpdateDownloadProgress) onProgress,
    required UpdateDownloadCancellation cancellation,
    Duration idleTimeout = _transferIdleTimeout,
  }) async {
    cancellation._check();
    final partial = File('${file.path}.part');
    final client = HttpClient()
      ..connectionTimeout = _responseTimeout
      ..autoUncompress = false;
    cancellation._client = client;
    try {
      final request = await client
          .getUrl(Uri.parse(release.downloadUrl))
          .timeout(_responseTimeout,
              onTimeout: () =>
                  throw TimeoutException('Kết nối GitHub mất quá lâu.'));
      cancellation._check();
      request.headers
        ..set(HttpHeaders.userAgentHeader, 'CamNangChamVoYeu-AppUpdater')
        ..set(HttpHeaders.acceptEncodingHeader, 'identity');
      final response = await request.close().timeout(_responseTimeout,
          onTimeout: () => throw TimeoutException('GitHub phản hồi quá lâu.'));
      cancellation._check();
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Không tải được APK (mã ${response.statusCode}).');
      }
      final length = response.contentLength;
      final expected = length >= 0 ? length : release.sizeBytes;
      if ((expected ?? 0) > _maxApkSize) {
        throw const FormatException('Tệp APK vượt quá giới hạn tải an toàn.');
      }

      var received = 0;
      final ticker = Stopwatch()..start();
      onProgress(UpdateDownloadProgress(UpdateDownloadStage.downloading,
          total: expected));
      final sink = await partial.open(mode: FileMode.write);
      try {
        await for (final chunk
            in response.timeout(idleTimeout, onTimeout: (sink) {
          sink.addError(TimeoutException(
              'Không nhận được dữ liệu mới từ GitHub. Hãy kiểm tra mạng và thử lại.'));
          sink.close();
        })) {
          cancellation._check();
          received += chunk.length;
          if (received > _maxApkSize) {
            throw const FormatException(
                'Tệp APK vượt quá giới hạn tải an toàn.');
          }
          await sink.writeFrom(chunk);
          if (ticker.elapsedMilliseconds >= 150) {
            ticker.reset();
            onProgress(UpdateDownloadProgress(UpdateDownloadStage.downloading,
                received: received, total: expected));
          }
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
      cancellation._check();
      if (received == 0 || (expected != null && received != expected)) {
        throw const FormatException('Tệp APK tải xuống không đầy đủ.');
      }

      onProgress(UpdateDownloadProgress(UpdateDownloadStage.verifying,
          received: received, total: expected ?? received));
      final actual = (await sha256.bind(partial.openRead()).first).toString();
      cancellation._check();
      if (actual.toLowerCase() != release.digest.toLowerCase()) {
        throw const FormatException(
            'Tệp APK không khớp mã kiểm tra SHA-256. Đã xóa tệp để an toàn.');
      }

      await partial.rename(file.path);
    } catch (_) {
      if (await partial.exists()) await partial.delete();
      cancellation._check();
      rethrow;
    } finally {
      cancellation._client = null;
      client.close(force: true);
    }
  }

  /// So sánh phiên bản dạng semver `major.minor.patch`; hậu tố `+build`
  /// hay `-pre-release` không làm thay đổi thứ tự ba số chính.
  static bool isNewer(String candidate, String installed) {
    final candidateParts = _numericVersion(candidate);
    final installedParts = _numericVersion(installed);
    if (candidateParts == null || installedParts == null) {
      throw const FormatException('Số phiên bản phát hành không hợp lệ.');
    }
    for (var i = 0; i < 3; i++) {
      final comparison = candidateParts[i].compareTo(installedParts[i]);
      if (comparison != 0) return comparison > 0;
    }
    return false;
  }

  static List<int>? _numericVersion(String version) {
    final match =
        RegExp(r'^(\d+)\.(\d+)\.(\d+)(?:[+-].*)?$').firstMatch(version);
    if (match == null) return null;
    return [
      int.parse(match[1]!),
      int.parse(match[2]!),
      int.parse(match[3]!),
    ];
  }
}
