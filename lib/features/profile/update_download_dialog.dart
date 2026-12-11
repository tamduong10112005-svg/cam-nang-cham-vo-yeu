import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_update_service.dart';

class UpdateDownloadDialog extends StatefulWidget {
  const UpdateDownloadDialog({super.key, required this.release});
  final AppRelease release;

  @override
  State<UpdateDownloadDialog> createState() => _UpdateDownloadDialogState();
}

class _UpdateDownloadDialogState extends State<UpdateDownloadDialog> {
  UpdateDownloadCancellation? _cancellation;
  var _progress = const UpdateDownloadProgress(UpdateDownloadStage.connecting);
  bool _busy = true;
  bool _cancelling = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_download());
  }

  @override
  void dispose() {
    _cancellation?.cancel();
    super.dispose();
  }

  Future<void> _download() async {
    final cancellation = UpdateDownloadCancellation();
    _cancellation = cancellation;
    setState(() {
      _busy = true;
      _cancelling = false;
      _error = null;
      _progress = const UpdateDownloadProgress(UpdateDownloadStage.connecting);
    });
    try {
      final started = await AppUpdateService.downloadAndInstall(
        widget.release,
        cancellation: cancellation,
        onProgress: (progress) {
          if (mounted && !_cancelling) setState(() => _progress = progress);
        },
      );
      if (!mounted) return;
      if (started) {
        Navigator.pop(context);
      } else {
        _fail('Android chưa cho phép mở trình cài đặt.');
      }
    } on UpdateDownloadCancelled {
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      _fail(switch (error) {
        TimeoutException() => error.message ?? 'Tải quá lâu. Hãy thử lại.',
        HttpException() => error.message,
        FormatException() => error.message,
        _ =>
          'Không tải hoặc mở được bản cập nhật. Hãy kiểm tra mạng và dung lượng trống.',
      });
    }
  }

  void _fail(String error) => setState(() {
        _busy = false;
        _error = error;
      });

  Future<void> _openInBrowser() async {
    final opened = await launchUrl(Uri.parse(widget.release.downloadUrl),
        mode: LaunchMode.externalApplication);
    if (!mounted) return;
    if (opened) {
      Navigator.pop(context);
    } else {
      _fail('Không mở được trình duyệt để tải APK.');
    }
  }

  static String _mb(int bytes) =>
      '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

  String get _status {
    if (_cancelling) return 'Đang hủy tải…';
    return switch (_progress.stage) {
      UpdateDownloadStage.connecting => 'Đang kết nối GitHub…',
      UpdateDownloadStage.downloading when _progress.fraction != null =>
        '${(_progress.fraction! * 100).floor()}% · ${_mb(_progress.received)} / ${_mb(_progress.total!)}',
      UpdateDownloadStage.downloading => 'Đã tải ${_mb(_progress.received)}',
      UpdateDownloadStage.verifying => 'Đã tải xong. Đang kiểm tra tệp…',
      UpdateDownloadStage.installing => 'Đang mở trình cài đặt Android…',
    };
  }

  @override
  Widget build(BuildContext context) => PopScope<void>(
        canPop: !_busy,
        child: AlertDialog(
          title: Text('Cập nhật ${widget.release.version}'),
          content: _busy
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LinearProgressIndicator(
                      value: _progress.stage == UpdateDownloadStage.downloading
                          ? _progress.fraction
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Text(_status),
                  ],
                )
              : Text(_error ?? 'Không tải được bản cập nhật.'),
          actions: [
            if (_busy)
              TextButton(
                onPressed: _cancelling ||
                        _progress.stage == UpdateDownloadStage.installing
                    ? null
                    : () {
                        setState(() => _cancelling = true);
                        _cancellation?.cancel();
                      },
                child: const Text('Hủy tải'),
              )
            else ...[
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Đóng')),
              TextButton(
                  onPressed: _openInBrowser,
                  child: const Text('Tải qua trình duyệt')),
              FilledButton(onPressed: _download, child: const Text('Thử lại')),
            ],
          ],
        ),
      );
}
