import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'local_store.dart';
import 'notification_service.dart';

/// Xử lý hành động báo thức chạy trong isolate nền (khi app đã đóng).
/// Hiện hỗ trợ nút "Ngủ thêm 10 phút": hủy lịch hiện tại và dặn lại sau 10 phút.
@pragma('vm:entry-point')
Future<void> alarmActionBackground(NotificationResponse response) async {
  if (response.actionId != 'alarm_snooze_10') return;
  final plugin = FlutterLocalNotificationsPlugin();
  tzdata.initializeTimeZones();
  try {
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
  } catch (_) {
    tz.setLocalLocation(tz.getLocation('UTC'));
  }

  const channelId = 'alarm_clock_alarm_gentle';
  final android = plugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
  await android?.createNotificationChannel(const AndroidNotificationChannel(
    channelId,
    'Báo thức · Chuông nhẹ',
    description: 'Âm thanh báo thức trong ứng dụng',
    importance: Importance.max,
    playSound: true,
    sound: RawResourceAndroidNotificationSound('alarm_gentle'),
    enableVibration: true,
    audioAttributesUsage: AudioAttributesUsage.alarm,
  ));

  final baseId = response.id ?? NotificationService.alarmIdBase;
  await plugin.cancel(id: baseId);
  await plugin.zonedSchedule(
    id: baseId + 700000,
    title: 'Báo thức',
    body: 'Ngủ thêm 10 phút — đã đến giờ dậy lại.',
    scheduledDate: tz.TZDateTime.now(tz.local).add(const Duration(minutes: 10)),
    notificationDetails: const NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        'Báo thức · Chuông nhẹ',
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.alarm,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        fullScreenIntent: true,
        playSound: true,
        enableVibration: true,
        sound: RawResourceAndroidNotificationSound('alarm_gentle'),
        visibility: NotificationVisibility.public,
        autoCancel: true,
      ),
    ),
    androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    payload: 'alarm_snooze',
  );
}

/// Một âm báo thức đóng gói sẵn trong ứng dụng.
class AlarmSound {
  const AlarmSound(this.key, this.label);
  final String key;
  final String label;
}

/// Danh sách âm báo thức, khớp với `assets/sounds/` và `res/raw/` Android.
const alarmSounds = <AlarmSound>[
  AlarmSound('alarm_gentle', 'Chuông nhẹ'),
  AlarmSound('alarm_chime', 'Chuông trong'),
  AlarmSound('alarm_bell', 'Chuông cổ điển'),
];

String alarmSoundLabel(String key) {
  for (final sound in alarmSounds) {
    if (sound.key == key) return sound.label;
  }
  return alarmSounds.first.label;
}

/// ID thông báo cho một báo thức; dải báo thức bắt đầu từ 2.000.000.000.
int alarmNotificationId(AlarmEntry alarm, int slot) =>
    NotificationService.alarmIdBase +
    ((alarm.id.hashCode & 0x7fffffff) % 1000000) * 10 +
    slot;

/// Lên lịch báo thức, nghe thử âm thanh và chỉnh âm lượng loa báo thức.
class AlarmService {
  AlarmService._();
  static final instance = AlarmService._();
  static const _volumeChannel =
      MethodChannel('vn.camnangchamvoyeu/alarm_volume');

  AudioPlayer? _player;
  String? _previewKey;
  final List<Timer> _webTimers = [];
  final Set<int> _scheduledIds = {};

  /// Gọi khi trạng thái nghe thử đổi (bắt đầu hoặc kết thúc).
  VoidCallback? onPreviewChanged;

  String? get previewKey => _previewKey;

  /// Hủy các lịch cũ rồi lên lịch lại toàn bộ báo thức đang bật.
  ///
  /// Trả về `true` nếu đồng hồ hệ thống cho phép báo thức chính xác
  /// (`exactAllowWhileIdle`), `false` khi phải dùng chế độ gần đúng.
  Future<bool> rescheduleAlarms(LocalStore store) async {
    await NotificationService.instance.initialize();
    final now = DateTime.now();
    for (final alarm in store.alarms) {
      if (alarm.enabled &&
          alarm.mode == 'once' &&
          nextOccurrence(alarm, now) == null) {
        await store.setAlarmEnabled(alarm.id, false);
      }
    }
    await applySystemVolume(store.alarmVolume);
    if (kIsWeb) {
      _rescheduleWeb(store);
      return true;
    }

    final plugin = NotificationService.instance.plugin;
    final canExact = await _canScheduleExact(plugin);
    final mode = canExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    final schedules = <({
      AlarmEntry alarm,
      int slot,
      DateTime date,
      DateTimeComponents? repeat
    })>[
      for (final alarm in store.alarms.where((item) => item.enabled))
        for (final occurrence in _occurrences(alarm, now))
          (
            alarm: alarm,
            slot: occurrence.slot,
            date: occurrence.date,
            repeat: occurrence.repeat,
          )
    ];
    final ids = <int>{
      ..._scheduledIds,
      for (final item in schedules) alarmNotificationId(item.alarm, item.slot)
    };
    for (final id in ids) {
      await plugin.cancel(id: id);
    }
    _scheduledIds.clear();
    await _ensureChannels(plugin);
    for (final item in schedules) {
      final id = alarmNotificationId(item.alarm, item.slot);
      await plugin.zonedSchedule(
        id: id,
        title: 'Báo thức',
        body: item.alarm.label.trim().isEmpty
            ? 'Đã đến giờ báo thức'
            : item.alarm.label.trim(),
        scheduledDate: tz.TZDateTime(tz.local, item.date.year, item.date.month,
            item.date.day, item.date.hour, item.date.minute),
        notificationDetails: _details(item.alarm),
        androidScheduleMode: mode,
        matchDateTimeComponents: item.repeat,
        payload: 'alarm:${item.alarm.id}',
      );
      _scheduledIds.add(id);
    }
    return canExact;
  }

  /// Kiểm tra và xin quyền báo thức chính xác trên Android.
  Future<bool> ensureExactPermission() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return true;
    await NotificationService.instance.initialize();
    final android = NotificationService.instance.plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return true;
    if (await android.canScheduleExactNotifications() ?? false) return true;
    return await android.requestExactAlarmsPermission() ?? false;
  }

  /// Đặt âm lượng loa báo thức của máy (Android) theo phần trăm 0–100.
  Future<void> applySystemVolume(int volume) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _volumeChannel.invokeMethod<void>(
          'setAlarmVolume', {'volume': volume.clamp(0, 100)});
    } catch (_) {
      // Thiết bị không cho đổi âm lượng hệ thống: bỏ qua, vẫn giữ giá trị.
    }
  }

  /// Phát thử một âm báo thức, tự dừng âm đang phát trước đó.
  Future<void> playPreview(String soundKey, int volumePercent) async {
    final player = _ensurePlayer();
    await stopPreview();
    _previewKey = soundKey;
    onPreviewChanged?.call();
    try {
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume((volumePercent / 100).clamp(0.0, 1.0));
      await player.play(AssetSource('sounds/$soundKey.wav'));
    } catch (_) {
      _previewKey = null;
      onPreviewChanged?.call();
    }
  }

  Future<void> stopPreview() async {
    final player = _player;
    _previewKey = null;
    onPreviewChanged?.call();
    if (player == null) return;
    try {
      await player.stop();
    } catch (_) {
      // Bỏ qua lỗi dừng khi trình duyệt/thiết bị chưa sẵn sàng.
    }
  }

  AudioPlayer _ensurePlayer() {
    final existing = _player;
    if (existing != null) return existing;
    final created = AudioPlayer();
    created.onPlayerComplete.listen((_) {
      _previewKey = null;
      onPreviewChanged?.call();
    });
    _player = created;
    return created;
  }

  Future<bool> _canScheduleExact(FlutterLocalNotificationsPlugin plugin) async {
    final android = plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return false;
    try {
      return await android.canScheduleExactNotifications() ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> _ensureChannels(FlutterLocalNotificationsPlugin plugin) async {
    final android = plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;
    for (final sound in alarmSounds) {
      try {
        await android.createNotificationChannel(AndroidNotificationChannel(
          'alarm_clock_${sound.key}',
          'Báo thức · ${sound.label}',
          description: 'Âm thanh báo thức trong ứng dụng',
          importance: Importance.max,
          playSound: true,
          sound: RawResourceAndroidNotificationSound(sound.key),
          enableVibration: true,
          audioAttributesUsage: AudioAttributesUsage.alarm,
        ));
      } catch (_) {
        // Android cũ hơn 8.0 không có kênh thông báo.
      }
    }
  }

  NotificationDetails _details(AlarmEntry alarm) => NotificationDetails(
        android: AndroidNotificationDetails(
          'alarm_clock_${alarm.soundKey}',
          'Báo thức · ${alarmSoundLabel(alarm.soundKey)}',
          channelDescription: 'Âm thanh báo thức trong ứng dụng',
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          audioAttributesUsage: AudioAttributesUsage.alarm,
          fullScreenIntent: true,
          playSound: true,
          enableVibration: alarm.vibrate,
          sound: RawResourceAndroidNotificationSound(alarm.soundKey),
          visibility: NotificationVisibility.public,
          autoCancel: alarm.mode == 'once',
          actions: const [
            AndroidNotificationAction('alarm_snooze_10', 'Ngủ thêm 10 phút',
                showsUserInterface: false),
            AndroidNotificationAction('alarm_dismiss', 'Tắt báo thức',
                showsUserInterface: true)
          ],
        ),
        iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
            interruptionLevel: InterruptionLevel.timeSensitive),
        web: const WebNotificationDetails(),
      );

  List<({int slot, DateTime date, DateTimeComponents? repeat})> _occurrences(
      AlarmEntry alarm, DateTime now) {
    if (alarm.mode == 'weekdays') {
      final weekdays = alarm.weekdays
          .where((day) => day >= 1 && day <= 7)
          .toSet()
          .toList()
        ..sort();
      final today = DateTime(now.year, now.month, now.day);
      return [
        for (final weekday in weekdays)
          (
            slot: weekday,
            date: _nextWeekday(today, weekday, alarm.hour, alarm.minute, now),
            repeat: DateTimeComponents.dayOfWeekAndTime,
          )
      ];
    }
    final next = nextOccurrence(alarm, now);
    if (next == null) return const [];
    return [
      (
        slot: 0,
        date: next,
        repeat: switch (alarm.mode) {
          'daily' => DateTimeComponents.time,
          'monthly' => DateTimeComponents.dayOfMonthAndTime,
          'yearly' => DateTimeComponents.dateAndTime,
          _ => null,
        },
      )
    ];
  }

  DateTime _nextWeekday(
      DateTime today, int weekday, int hour, int minute, DateTime now) {
    final offset = (weekday - today.weekday + 7) % 7;
    var candidate =
        DateTime(today.year, today.month, today.day + offset, hour, minute);
    if (!candidate.isAfter(now)) {
      candidate = DateTime(
          today.year, today.month, today.day + offset + 7, hour, minute);
    }
    return candidate;
  }

  /// Web/PWA: chỉ hẹn giờ khi ứng dụng đang mở, không lên lịch nền.
  void _rescheduleWeb(LocalStore store) {
    for (final timer in _webTimers) {
      timer.cancel();
    }
    _webTimers.clear();
    for (final alarm in store.alarms.where((item) => item.enabled)) {
      final next = nextOccurrence(alarm, DateTime.now());
      if (next == null) continue;
      final delay = next.difference(DateTime.now());
      if (delay.isNegative || delay == Duration.zero) continue;
      _webTimers.add(Timer(delay, () async {
        try {
          await NotificationService.instance.plugin.show(
            id: alarmNotificationId(alarm, 0),
            title: 'Báo thức',
            body: alarm.label.trim().isEmpty
                ? 'Đã đến giờ báo thức'
                : alarm.label.trim(),
            notificationDetails:
                const NotificationDetails(web: WebNotificationDetails()),
          );
        } catch (_) {
          // Trình duyệt chặn thông báo: vẫn phát âm thanh khi tab đang mở.
        }
        await playPreview(alarm.soundKey, alarm.volume);
        if (alarm.mode == 'once') {
          await store.setAlarmEnabled(alarm.id, false);
        }
        _rescheduleWeb(store);
      }));
    }
  }
}
