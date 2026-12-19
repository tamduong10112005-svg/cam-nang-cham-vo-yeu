import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'local_store.dart';
import 'advance.dart';
import 'notification_service.dart';

const _alarmIdRange = 10000000;
const _snoozeIdBase = NotificationService.alarmIdBase + _alarmIdRange;
const _snoozePrefix = 'alarm_snooze_';
const previewDuration = Duration(seconds: 7);
const _legacyNoLoop = 'once_sound';

/// Nút tắt dùng ActionBroadcastReceiver để hủy thông báo ngay trên Android.
@pragma('vm:entry-point')
Future<void> alarmActionBackground(NotificationResponse response) async {
  final action = response.actionId ?? '';
  if (!action.startsWith(_snoozePrefix) || response.id == null) return;
  final parts = action.substring(_snoozePrefix.length).split('_');
  final minutes = int.tryParse(parts.first);
  final seconds = parts.length == 1 ? 60 : int.tryParse(parts.last);
  if (minutes == null ||
      seconds == null ||
      !alarmDelays.contains(minutes) ||
      !alarmDurations.contains(seconds)) {
    return;
  }
  final plugin = FlutterLocalNotificationsPlugin();

  final android = plugin.resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin>();
  final values = response.payload?.split(':') ?? [];
  final soundKey =
      values.length >= 3 ? _validSoundKey(values[1]) : alarmSounds.first.key;
  final vibrate = values.length < 3 || values[2] == '1';
  final canLoop = values.isEmpty || values.last != _legacyNoLoop;
  final exact = await android?.canScheduleExactNotifications() ?? false;
  final offset =
      (response.id! - NotificationService.alarmIdBase) % _alarmIdRange;
  await plugin.zonedSchedule(
    id: _snoozeIdBase + offset,
    title: 'Báo thức',
    body: 'Đã đến giờ reo lại.',
    scheduledDate: tz.TZDateTime.now(tz.UTC).add(Duration(minutes: minutes)),
    notificationDetails: NotificationDetails(
      android: _alarmAndroidDetails(soundKey, vibrate,
          canLoop: canLoop, seconds: seconds, minutes: minutes),
    ),
    androidScheduleMode: exact
        ? AndroidScheduleMode.alarmClock
        : AndroidScheduleMode.inexactAllowWhileIdle,
    payload:
        'alarm_snooze:$soundKey:${vibrate ? 1 : 0}${canLoop ? '' : ':$_legacyNoLoop'}',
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
  if (_isCustomSound(key)) return 'Âm thanh cá nhân';
  for (final sound in alarmSounds) {
    if (sound.key == key) return sound.label;
  }
  return alarmSounds.first.label;
}

final _customKey = RegExp(
    r'^custom_[a-f0-9]{32}\.(mp3|m4a|aac|wav|ogg|opus|flac|amr|3gp|webm)$');
bool _isCustomSound(String key) => _customKey.hasMatch(key);

String _validSoundKey(String key) =>
    _isCustomSound(key) || alarmSounds.any((sound) => sound.key == key)
        ? key
        : alarmSounds.first.key;

AndroidNotificationSound _notificationSound(String key) => _isCustomSound(key)
    ? UriAndroidNotificationSound(
        'content://vn.camnangchamvoyeu.fileprovider/alarm_sounds/$key')
    : RawResourceAndroidNotificationSound(key);

String _alarmChannelId(String soundKey, bool vibrate) =>
    'alarm_alert_v2_${soundKey}_${vibrate ? 'vibrate' : 'sound'}';

String _alarmChannelName(String soundKey, bool vibrate) =>
    'Báo thức · ${alarmSoundLabel(soundKey)}${vibrate ? ' · Có rung' : ''}';

AndroidNotificationDetails _alarmAndroidDetails(String soundKey, bool vibrate,
        {bool test = false,
        bool canLoop = true,
        int seconds = 60,
        int minutes = 10}) =>
    AndroidNotificationDetails(
      _alarmChannelId(soundKey, vibrate),
      _alarmChannelName(soundKey, vibrate),
      icon: 'ic_alarm_notification',
      channelDescription: 'Âm thanh báo thức trong ứng dụng',
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      playSound: true,
      enableVibration: vibrate,
      sound: _notificationSound(soundKey),
      visibility: NotificationVisibility.public,
      autoCancel: false,
      fullScreenIntent: !test,
      timeoutAfter: test
          ? previewDuration.inMilliseconds
          : seconds == 0
              ? null
              : seconds * 1000,
      // Android Notification.FLAG_INSISTENT: lặp chuông tới khi được tắt.
      additionalFlags: !test && canLoop ? Int32List.fromList([4]) : null,
      actions: [
        if (!test)
          AndroidNotificationAction(
              '$_snoozePrefix${minutes}_$seconds', 'Reo lại sau $minutes phút'),
        const AndroidNotificationAction('alarm_dismiss', 'Tắt báo thức'),
      ],
    );

/// ID thông báo cho một báo thức; dải báo thức bắt đầu từ 2.000.000.000.
int alarmNotificationId(AlarmEntry alarm, int slot) =>
    NotificationService.alarmIdBase +
    ((alarm.id.hashCode & 0x7fffffff) % (_alarmIdRange ~/ 10)) * 10 +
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
  Timer? _ringStopTimer;
  final ringing = ValueNotifier<AlarmEntry?>(null);
  final _delayed = <String, Timer>{};
  Future<void> _ring(AlarmEntry alarm) async {
    await _playSound(alarm.soundKey, alarm.volume,
        loop: true, seconds: alarm.ringSeconds);
    ringing.value = alarm;
    if (_previewKey == null && alarm.ringSeconds > 0) {
      _ringStopTimer = Timer(
          Duration(seconds: alarm.ringSeconds), () => unawaited(stopPreview()));
    }
  }

  void delayRing() {
    final alarm = ringing.value;
    if (alarm == null) return;
    unawaited(stopPreview());
    _delayed.remove(alarm.id)?.cancel();
    _delayed[alarm.id] = Timer(Duration(minutes: alarm.delayMinutes), () {
      _delayed.remove(alarm.id);
      unawaited(_ring(alarm));
    });
  }

  int _playbackGeneration = 0;

  static bool get usesAndroidAlarmVolume =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Gọi khi trạng thái nghe thử đổi (bắt đầu hoặc kết thúc).
  VoidCallback? onPreviewChanged;

  String? get previewKey => _previewKey;

  /// Làm mới lịch đang bật và bỏ lịch đã tắt hoặc đã xóa.
  ///
  /// Trả về `true` nếu đồng hồ hệ thống cho phép báo thức chính xác
  /// (`alarmClock`), `false` khi phải dùng chế độ gần đúng.
  Future<bool> rescheduleAlarms(LocalStore store,
      {bool preserveOverdue = false}) async {
    await NotificationService.instance.initialize();
    final now = DateTime.now();
    final plugin = NotificationService.instance.plugin;
    final pending = kIsWeb
        ? <PendingNotificationRequest>[]
        : await plugin.pendingNotificationRequests();
    final pendingIds = pending.map((request) => request.id).toSet();
    final overdueIds = <int>{};
    for (final alarm in store.alarms) {
      if (alarm.enabled &&
          alarm.mode == 'once' &&
          nextOccurrence(alarm, now) == null) {
        final id = alarmNotificationId(alarm, 0);
        if (preserveOverdue && pendingIds.contains(id)) {
          // Android can still deliver an inexact alarm after its requested minute.
          overdueIds.add(id);
        } else {
          await store.setAlarmEnabled(alarm.id, false);
        }
      }
    }
    if (kIsWeb) {
      _rescheduleWeb(store);
      return true;
    }

    final canExact = await _canScheduleExact(plugin);
    if (usesAndroidAlarmVolume) {
      final rows = <Map<String, Object?>>[
        for (final item in store.alarms)
          if (!item.enabled &&
              item.mode == 'once' &&
              nextOccurrence(item, now) == null)
            {'key': 'a:${item.id}', 'retain': true},
      ];
      for (final alarm in store.alarms.where((a) => a.enabled)) {
        final due = nextOccurrence(alarm, now);
        if (due == null) continue;
        final sound = await _resolveSoundKey(alarm.soundKey);
        await _createAlarmChannel(plugin, sound, alarm.vibrate);
        final first = alarm.mode == 'once'
            ? due
            : DateTime(2000, 1, 1, alarm.hour, alarm.minute);
        rows.add({
          'key': 'a:${alarm.id}',
          'alarm': true,
          'title': 'Báo thức',
          'body': alarm.label.trim().isEmpty
              ? 'Đã đến giờ báo thức'
              : alarm.label.trim(),
          'start': first.toIso8601String(),
          'mode': alarm.mode,
          'weekdays': alarm.weekdays,
          'day': alarm.monthDay ?? alarm.dayOfMonth ?? 1,
          'month': alarm.month ?? 1,
          'leads': [if (alarm.leadMinutes > 0) alarm.leadMinutes],
          'channel': _alarmChannelId(sound, alarm.vibrate),
          'sound': _isCustomSound(sound)
              ? 'content://vn.camnangchamvoyeu.fileprovider/alarm_sounds/$sound'
              : 'android.resource://vn.camnangchamvoyeu/raw/$sound',
          'seconds': alarm.ringSeconds,
          'delay': alarm.delayMinutes,
          'vibrate': alarm.vibrate,
        });
      }
      if (await Advance.sync('a:', rows)) {
        for (final request in pending) {
          if (request.id >= NotificationService.alarmIdBase &&
              request.id < _snoozeIdBase &&
              !overdueIds.contains(request.id)) {
            await plugin.cancel(id: request.id);
          }
        }
        return canExact;
      }
    }
    final canLoop = await _supportsAlarmTimeout();
    var exact = canExact;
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
    final desiredIds = <int>{
      ...overdueIds,
      for (final item in schedules) alarmNotificationId(item.alarm, item.slot)
    };
    for (final request in pending) {
      if (request.id >= NotificationService.alarmIdBase &&
          request.id < _snoozeIdBase &&
          !(request.payload?.startsWith('alarm_snooze') ?? false) &&
          !desiredIds.contains(request.id)) {
        await plugin.cancel(id: request.id);
      }
    }
    for (final item in schedules) {
      final id = alarmNotificationId(item.alarm, item.slot);
      final soundKey = await _resolveSoundKey(item.alarm.soundKey);
      final alarmDate = item.repeat == null
          ? tz.TZDateTime.from(item.date, tz.UTC)
          : tz.TZDateTime.from(item.date, tz.local);
      if (!alarmDate.isAfter(DateTime.now())) continue;
      await _createAlarmChannel(plugin, soundKey, item.alarm.vibrate);
      Future<void> schedule(AndroidScheduleMode mode) => plugin.zonedSchedule(
            id: id,
            title: 'Báo thức',
            body: item.alarm.label.trim().isEmpty
                ? 'Đã đến giờ báo thức'
                : item.alarm.label.trim(),
            scheduledDate: alarmDate,
            notificationDetails: _details(item.alarm, soundKey, canLoop),
            androidScheduleMode: mode,
            matchDateTimeComponents: item.repeat,
            payload:
                'alarm:$soundKey:${item.alarm.vibrate ? 1 : 0}:${item.alarm.id}${canLoop ? '' : ':$_legacyNoLoop'}',
          );
      try {
        await schedule(exact
            ? AndroidScheduleMode.alarmClock
            : AndroidScheduleMode.inexactAllowWhileIdle);
      } on PlatformException catch (error) {
        if (!exact || error.code != 'exact_alarms_not_permitted') rethrow;
        exact = false;
        await schedule(AndroidScheduleMode.inexactAllowWhileIdle);
      }
    }
    return exact;
  }

  Future<AndroidFlutterLocalNotificationsPlugin?> _createAlarmChannel(
      FlutterLocalNotificationsPlugin plugin,
      String soundKey,
      bool vibrate) async {
    final android = plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return null;
    final id = _alarmChannelId(soundKey, vibrate);
    await android.createNotificationChannel(AndroidNotificationChannel(
      id,
      _alarmChannelName(soundKey, vibrate),
      description: 'Âm thanh báo thức trong ứng dụng',
      importance: Importance.max,
      sound: _notificationSound(soundKey),
      enableVibration: vibrate,
      audioAttributesUsage: AudioAttributesUsage.alarm,
    ));
    return android;
  }

  /// Kiểm tra cài đặt Android trước khi gửi thông báo thật qua kênh báo thức.
  Future<String> testAndroidAlert(String sound, bool vibrate) async {
    final notifications = NotificationService.instance;
    if (!await notifications.requestPermission()) {
      return 'Android đang chặn thông báo của app. Hãy bật quyền thông báo trong Cài đặt.';
    }
    final plugin = notifications.plugin;
    final key = await _resolveSoundKey(sound);
    final android = await _createAlarmChannel(plugin, key, vibrate);
    final id = _alarmChannelId(key, vibrate);
    final channels = await android?.getNotificationChannels();
    final channel = channels?.where((channel) => channel.id == id).firstOrNull;
    if (channel?.importance == Importance.none) {
      return 'Kênh báo thức đang bị tắt. Hãy bật lại kênh Báo thức trong cài đặt thông báo Android.';
    }
    await plugin.show(
      id: _snoozeIdBase + _alarmIdRange,
      title: 'Thử báo thức',
      body: 'Thông báo thử từ Cẩm nang chăm vợ yêu.',
      notificationDetails: NotificationDetails(
        android: _alarmAndroidDetails(key, vibrate, test: true),
      ),
    );
    final volume = await _volumeChannel.invokeMethod<int>('getAlarmVolume');
    if (volume == 0 || channel?.playSound == false) {
      return 'Đã gửi thông báo thử. Âm lượng hoặc âm thanh kênh báo thức đang tắt.';
    }
    return 'Đã gửi thông báo thử. Hãy kiểm tra tiếng chuông.';
  }

  Future<void> openAndroidNotificationSettings() =>
      _volumeChannel.invokeMethod<void>('openNotificationSettings');

  Future<bool?> canUseFullScreen() async {
    if (!usesAndroidAlarmVolume) return null;
    try {
      return await _volumeChannel.invokeMethod<bool>('canUseFullScreen');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<bool> allowFullScreen() async {
    try {
      await NotificationService.instance.initialize();
      return await NotificationService.instance.plugin
              .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin>()
              ?.requestFullScreenIntentPermission() ??
          false;
    } on PlatformException {
      return false;
    }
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
  Future<int?> applySystemVolume(int volume) async {
    if (!usesAndroidAlarmVolume) return null;
    try {
      return await _volumeChannel.invokeMethod<int>(
          'setAlarmVolume', {'volume': volume.clamp(0, 100)});
    } catch (_) {
      return readSystemVolume();
    }
  }

  Future<int?> readSystemVolume() async {
    if (!usesAndroidAlarmVolume) return null;
    try {
      return await _volumeChannel.invokeMethod<int>('getAlarmVolume');
    } catch (_) {
      return null;
    }
  }

  Future<void> useAlarmVolumeButtons(bool active) async {
    if (!usesAndroidAlarmVolume) return;
    try {
      await _volumeChannel
          .invokeMethod<void>('setAlarmVolumeControls', {'active': active});
    } on PlatformException catch (_) {
      // Thanh trượt vẫn đọc và ghi âm lượng nếu máy không đổi được phím.
    } on MissingPluginException {
      // Kênh Android chưa sẵn sàng.
    }
  }

  Future<bool> _supportsAlarmTimeout() async {
    if (!usesAndroidAlarmVolume) return true;
    try {
      return await _volumeChannel.invokeMethod<bool>('supportsAlarmTimeout') ??
          false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<List<AlarmSound>> customSounds() async {
    if (!usesAndroidAlarmVolume) return [];
    final entries = await _volumeChannel
            .invokeMapMethod<String, String>('listAlarmSounds') ??
        {};
    return entries.entries
        .map((item) => AlarmSound(item.key, item.value))
        .toList()
      ..sort((a, b) => a.label.compareTo(b.label));
  }

  Future<String?> importSound(String path, String name) => _volumeChannel
      .invokeMethod<String>('importAlarmSound', {'path': path, 'name': name});

  Future<void> clearCustomSounds() async {
    if (usesAndroidAlarmVolume) {
      await _volumeChannel.invokeMethod<void>('clearAlarmSounds');
    }
  }

  Future<String?> _customPath(String key) => usesAndroidAlarmVolume &&
          _isCustomSound(key)
      ? _volumeChannel.invokeMethod<String>('prepareAlarmSound', {'key': key})
      : Future.value();

  Future<String> _resolveSoundKey(String input) async {
    final key = _validSoundKey(input);
    if (_isCustomSound(key) && await _customPath(key) == null) {
      return alarmSounds.first.key;
    }
    return key;
  }

  /// Phát thử một âm báo thức, tự dừng âm đang phát trước đó.
  Future<void> playPreview(String soundKey, int volumePercent) =>
      _playSound(soundKey, volumePercent,
          loop: false, seconds: previewDuration.inSeconds);

  Future<void> _playSound(String soundKey, int volumePercent,
      {required bool loop, required int seconds}) async {
    final player = _ensurePlayer();
    await stopPreview();
    final generation = _playbackGeneration;
    _previewKey = soundKey;
    onPreviewChanged?.call();
    try {
      final path = await _customPath(soundKey);
      final key = _isCustomSound(soundKey)
          ? alarmSounds.first.key
          : _validSoundKey(soundKey);
      if (generation != _playbackGeneration) return;
      await player.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
      await player.setVolume(
          usesAndroidAlarmVolume ? 1.0 : (volumePercent / 100).clamp(0.0, 1.0));
      if (usesAndroidAlarmVolume) {
        await player.setAudioContext(AudioContext(
            android: const AudioContextAndroid(
          usageType: AndroidUsageType.alarm,
          audioFocus: AndroidAudioFocus.gainTransient,
        )));
      }
      if (generation != _playbackGeneration) return;

      await player.play(path == null
          ? AssetSource('sounds/$key.wav')
          : DeviceFileSource(path));
      if (generation == _playbackGeneration && seconds > 0) {
        _ringStopTimer =
            Timer(Duration(seconds: seconds), () => unawaited(stopPreview()));
      }
    } catch (_) {
      if (generation != _playbackGeneration) return;
      _ringStopTimer?.cancel();
      _previewKey = null;
      onPreviewChanged?.call();
    }
  }

  Future<void> stopPreview() async {
    ringing.value = null;
    _playbackGeneration++;
    _ringStopTimer?.cancel();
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

  NotificationDetails _details(
          AlarmEntry alarm, String soundKey, bool canLoop) =>
      NotificationDetails(
        android: _alarmAndroidDetails(soundKey, alarm.vibrate,
            canLoop: canLoop,
            seconds: alarm.ringSeconds,
            minutes: alarm.delayMinutes),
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
    _delayed.removeWhere((id, timer) {
      if (store.alarms
          .any((a) => a.id == id && (a.enabled || a.mode == 'once'))) {
        return false;
      }
      timer.cancel();
      return true;
    });
    for (final timer in _webTimers) {
      timer.cancel();
    }
    _webTimers.clear();
    for (final alarm in store.alarms.where((item) => item.enabled)) {
      final key = 'a:${alarm.id}';
      final next = Advance.nextAlarm(alarm, DateTime.now());
      if (next == null) continue;
      final delay = next.difference(DateTime.now());
      if (delay.isNegative || delay == Duration.zero) continue;
      if (delay > const Duration(days: 24)) {
        _webTimers
            .add(Timer(const Duration(days: 24), () => _rescheduleWeb(store)));
        continue;
      }
      final advance = delay - Duration(minutes: alarm.leadMinutes);
      if (alarm.leadMinutes > 0 && advance > Duration.zero) {
        _webTimers.add(Timer(advance, () async {
          final text = 'Báo thức · ${dueText(next)} ${alarm.label}';
          Advance.show((
            key: key,
            due: next,
            text: text,
            skip: () async {
              await Advance.skip(key, next);
              _rescheduleWeb(store);
            }
          ));
          try {
            await NotificationService.instance.plugin.show(
                id: alarmNotificationId(alarm, 1),
                title: 'Sắp đến giờ',
                body: text,
                notificationDetails:
                    const NotificationDetails(web: WebNotificationDetails()));
          } catch (_) {/* The in-app banner remains available. */}
        }));
      }
      _webTimers.add(Timer(delay, () async {
        Advance.hide(key);
        if (Advance.omitted(key, next)) return;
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
        await _ring(alarm);
        if (alarm.mode == 'once') {
          await store.setAlarmEnabled(alarm.id, false);
        }
        _rescheduleWeb(store);
      }));
    }
  }
}
