import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cam_nang_cham_vo_yeu/core/alarm_service.dart';
import 'package:cam_nang_cham_vo_yeu/core/local_store.dart';
import 'package:cam_nang_cham_vo_yeu/core/notification_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('snoozing keeps the recurring alarm and schedules a separate alert',
      () async {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'canScheduleExactNotifications') return false;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await alarmActionBackground(const NotificationResponse(
      notificationResponseType:
          NotificationResponseType.selectedNotificationAction,
      id: NotificationService.alarmIdBase + 51,
      actionId: 'alarm_snooze_10',
      payload: 'alarm:alarm_bell:0:test',
    ));

    expect(calls.map((call) => call.method),
        ['canScheduleExactNotifications', 'zonedSchedule']);
    final scheduled = calls.last;
    expect(
        scheduled.arguments['id'], NotificationService.alarmIdBase + 10000051);
    expect(scheduled.arguments['payload'], 'alarm_snooze:alarm_bell:0');
    final details = scheduled.arguments['platformSpecifics'] as Map;
    expect(details['fullScreenIntent'], isTrue);
    expect(details['playSound'], isTrue);
    expect(details['enableVibration'], isFalse);
    expect(details['timeoutAfter'], 60000);
    for (final seconds in alarmDurations) {
      for (final minutes in alarmDelays) {
        final before = DateTime.now().toUtc();
        await alarmActionBackground(NotificationResponse(
            notificationResponseType:
                NotificationResponseType.selectedNotificationAction,
            id: NotificationService.alarmIdBase + 51,
            actionId: 'alarm_snooze_${minutes}_$seconds',
            payload: 'alarm:alarm_bell:0:test'));
        final args = calls.last.arguments as Map;
        final next =
            DateTime.parse(args['scheduledDateTimeISO8601'] as String).toUtc();
        expect(next.difference(before).inSeconds, closeTo(minutes * 60, 2));
        final options = args['platformSpecifics'] as Map;
        expect(options['timeoutAfter'], seconds == 0 ? null : seconds * 1000);
        expect(options['actions'][0]['title'], 'Reo lại sau $minutes phút');
      }
    }
  });

  group('AlarmEntry', () {
    test('serializes every repeat mode field', () {
      const alarm = AlarmEntry(
        id: 'a1',
        label: 'Pha cà phê cho nàng',
        hour: 6,
        minute: 45,
        mode: 'weekdays',
        weekdays: [1, 5],
        soundKey: 'alarm_bell',
        volume: 55,
        ringSeconds: 0,
        delayMinutes: 30,
        vibrate: false,
      );
      final restored =
          AlarmEntry.fromJson(Map<String, dynamic>.from(alarm.toJson()));
      expect(restored.toJson(), alarm.toJson());
      expect(restored.soundKey, 'alarm_bell');
      expect(restored.volume, 55);
      expect(restored.vibrate, isFalse);
    });

    test('reads missing fields with backward-compatible defaults', () {
      final legacy = AlarmEntry.fromJson(
          <String, dynamic>{'id': 'old', 'hour': 8, 'minute': 5});
      expect(legacy.mode, 'daily');
      expect(legacy.label, isEmpty);
      expect(legacy.volume, 70);
      expect(legacy.ringSeconds, 60);
      expect(legacy.delayMinutes, 10);
      expect(legacy.soundKey, 'alarm_gentle');
      expect(legacy.enabled, isTrue);
      expect(legacy.weekdays, isEmpty);
    });

    test('clamps out-of-range time and volume values', () {
      final alarm = AlarmEntry.fromJson(<String, dynamic>{
        'id': 'x',
        'hour': 99,
        'minute': -3,
        'volume': 400,
        'mode': 'khong-ton-tai',
        'weekdays': [0, 3, 8],
      });
      expect(alarm.hour, 23);
      expect(alarm.minute, 0);
      expect(alarm.volume, 100);
      expect(alarm.mode, 'daily');
      expect(alarm.weekdays, [3]);
    });
  });

  test(
      'a future calendar date uses Android alarm-clock delivery at its local time',
      () async {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final store = LocalStore();
    await store.initialize();
    final now = DateTime.now();
    final chosenDate = DateTime(now.year, now.month, now.day + 3, 7, 15);
    await store.saveAlarm(AlarmEntry(
      id: 'calendar-date',
      mode: 'once',
      oneShotDate: chosenDate.toIso8601String(),
      hour: 7,
      minute: 15,
    ));
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'initialize' ||
          call.method == 'canScheduleExactNotifications') {
        return true;
      }
      if (call.method == 'pendingNotificationRequests') return <dynamic>[];
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    expect(await AlarmService.instance.rescheduleAlarms(store), isTrue);
    final args = calls
        .singleWhere((call) => call.method == 'zonedSchedule')
        .arguments as Map;
    expect(DateTime.parse(args['scheduledDateTimeISO8601'] as String).toLocal(),
        chosenDate);
    final details = args['platformSpecifics'] as Map;
    expect(details['scheduleMode'], 'alarmClock');
    expect(details['icon'], 'ic_alarm_notification');
    expect(details['timeoutAfter'], 60000);
  });

  test('snooze schedules a personal audio file through the private provider',
      () async {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    const key = 'custom_0123456789abcdef0123456789abcdef.m4a';
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await alarmActionBackground(const NotificationResponse(
      notificationResponseType:
          NotificationResponseType.selectedNotificationAction,
      id: NotificationService.alarmIdBase + 31,
      actionId: 'alarm_snooze_10',
      payload: 'alarm:$key:1:test',
    ));
    final details = calls.last.arguments['platformSpecifics'] as Map;
    expect(details['sound'],
        'content://vn.camnangchamvoyeu.fileprovider/alarm_sounds/$key');
    expect(details['enableVibration'], isTrue);
    expect(details['additionalFlags'], [4]);
  });

  group('nextOccurrence', () {
    final now = DateTime(2026, 12, 4, 10, 30); // Thứ 6.

    test('once returns the chosen date, null when passed', () {
      const alarm = AlarmEntry(
          id: 'once',
          hour: 7,
          minute: 0,
          mode: 'once',
          oneShotDate: '2026-12-25T00:00:00.000');
      expect(nextOccurrence(alarm, now), DateTime(2026, 12, 25, 7));

      const passed = AlarmEntry(
          id: 'past',
          hour: 7,
          minute: 0,
          mode: 'once',
          oneShotDate: '2026-12-01T00:00:00.000');
      expect(nextOccurrence(passed, now), isNull);
    });

    test('daily picks today or tomorrow by time of day', () {
      const later = AlarmEntry(id: 'd1', hour: 20, minute: 0);
      expect(nextOccurrence(later, now), DateTime(2026, 12, 4, 20));

      const passed = AlarmEntry(id: 'd2', hour: 7, minute: 0);
      expect(nextOccurrence(passed, now), DateTime(2026, 12, 5, 7));
    });

    test('weekdays returns the next selected weekday', () {
      const alarm = AlarmEntry(
          id: 'w', hour: 7, minute: 0, mode: 'weekdays', weekdays: [1, 5]);
      // Hôm nay là Thứ 6 và 07:00 đã qua → Thứ 2 tuần sau.
      expect(nextOccurrence(alarm, now), DateTime(2026, 12, 7, 7));

      const mondayOnly = AlarmEntry(
          id: 'w2', hour: 20, minute: 0, mode: 'weekdays', weekdays: [1]);
      expect(nextOccurrence(mondayOnly, now), DateTime(2026, 12, 7, 20));
    });

    test('weekdays without any selected day has no occurrence', () {
      const alarm =
          AlarmEntry(id: 'empty', hour: 7, minute: 0, mode: 'weekdays');
      expect(nextOccurrence(alarm, now), isNull);
    });

    test('monthly clamps to the last day of short months', () {
      const alarm = AlarmEntry(
          id: 'm', hour: 7, minute: 0, mode: 'monthly', monthDay: 31);
      expect(nextOccurrence(alarm, DateTime(2026, 4, 15, 10, 30)),
          DateTime(2026, 4, 30, 7));
      expect(nextOccurrence(alarm, DateTime(2026, 4, 30, 8, 0)),
          DateTime(2026, 5, 31, 7));
    });

    test('yearly clamps 29/02 in non leap years', () {
      const alarm = AlarmEntry(
          id: 'y',
          hour: 7,
          minute: 0,
          mode: 'yearly',
          month: 2,
          dayOfMonth: 29);
      expect(nextOccurrence(alarm, DateTime(2026, 1, 1, 10, 30)),
          DateTime(2026, 2, 28, 7));
    });
  });

  group('alarm storage', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
    });

    test('saves, toggles and deletes alarms', () async {
      final store = LocalStore();
      await store.initialize();
      await store.saveAlarm(
          const AlarmEntry(id: 'a', hour: 6, minute: 30, label: 'Chuông nhẹ'));
      await store.saveAlarm(
          const AlarmEntry(id: 'b', hour: 5, minute: 0, label: 'Sớm hơn'));
      expect(store.alarms.map((e) => e.id), ['b', 'a']);

      await store.setAlarmEnabled('a', false);
      expect(store.alarms.firstWhere((e) => e.id == 'a').enabled, isFalse);

      await store.deleteAlarm('b');
      expect(store.alarms.single.id, 'a');

      final reopened = LocalStore();
      await reopened.initialize();
      expect(reopened.alarms.single.label, 'Chuông nhẹ');
      expect(reopened.alarms.single.enabled, isFalse);
    });

    test('keeps alarms across backup and restores old backups', () async {
      final store = LocalStore();
      await store.initialize();
      await store.saveAlarm(const AlarmEntry(
          id: 'a',
          hour: 7,
          minute: 30,
          label: 'Đón nàng',
          mode: 'weekdays',
          weekdays: [1, 3]));
      await store.saveAlarmDefaults(soundKey: 'alarm_chime', volume: 40);
      final backup = await store.exportData();
      expect((backup['alarms'] as List).length, 1);

      await store.clearAll();
      await store.initialize();
      expect(store.alarms, isEmpty);
      await store.importData(backup);
      expect(store.alarms.single.label, 'Đón nàng');
      expect(store.alarms.single.weekdays, [1, 3]);
      expect(store.alarmSound, 'alarm_chime');
      expect(store.alarmVolume, 40);

      final legacy = Map<String, dynamic>.from(backup)..remove('alarms');
      await store.importData(legacy);
      expect(store.alarms, isEmpty);
    });
  });
}
