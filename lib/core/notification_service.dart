import 'package:flutter/foundation.dart';
import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'local_store.dart';

class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  /// Dải ID dành riêng cho báo thức và lịch ngủ thêm.
  static const int alarmIdBase = 2000000000;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final List<Timer> _webTimers = [];
  Future<void>? _initialization;

  /// Plugin dùng chung cho nhắc nhở và báo thức.
  FlutterLocalNotificationsPlugin get plugin => _plugin;

  Future<void> initialize({
    void Function(NotificationResponse response)? onBackgroundResponse,
  }) async {
    try {
      await (_initialization ??= _initialize(onBackgroundResponse));
    } catch (_) {
      _initialization = null;
      rethrow;
    }
  }

  Future<void> _initialize(
    void Function(NotificationResponse response)? onBackgroundResponse,
  ) async {
    tzdata.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('UTC'));
    }
    await _plugin.initialize(
        settings: const InitializationSettings(
          web: WebInitializationSettings(),
          android: AndroidInitializationSettings('ic_alarm_notification'),
          iOS: DarwinInitializationSettings(
              requestAlertPermission: false,
              requestBadgePermission: false,
              requestSoundPermission: false),
        ),
        onDidReceiveBackgroundNotificationResponse: onBackgroundResponse);
  }

  Future<bool> requestPermission() async {
    await initialize();
    if (defaultTargetPlatform == TargetPlatform.android) {
      final result = await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      return result ?? true;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final result = await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      return result ?? true;
    }
    if (kIsWeb) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                  WebFlutterLocalNotificationsPlugin>()
              ?.requestNotificationsPermission() ??
          false;
    }
    return true;
  }

  Future<void> reschedule(LocalStore store) async {
    await initialize();
    if (kIsWeb) {
      _rescheduleWeb(store);
      return;
    }
    final pending = await _plugin.pendingNotificationRequests();
    for (final request in pending.where((item) => item.id < alarmIdBase)) {
      await _plugin.cancel(id: request.id);
    }
    if (store.notificationEnabled('season')) {
      final now = tz.TZDateTime.now(tz.local);
      var first = tz.TZDateTime(tz.local, now.year, now.month, now.day,
          store.reminderHour, store.reminderMinute);
      if (!first.isAfter(now)) first = first.add(const Duration(days: 1));
      await _plugin.zonedSchedule(
        id: 10,
        title: 'Cẩm nang chăm vợ yêu',
        body: 'Mở cẩm nang để xem gợi ý chăm sóc theo mùa hôm nay.',
        scheduledDate: first,
        notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
                'seasonal_daily', 'Nhắc chăm sóc hằng ngày',
                channelDescription: 'Gợi ý chăm sóc theo mùa',
                importance: Importance.defaultImportance,
                priority: Priority.defaultPriority),
            iOS: DarwinNotificationDetails(
                presentAlert: true, presentSound: true)),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
    final now = tz.TZDateTime.now(tz.local);
    if (store.notificationEnabled('cycle') && store.nextCycleDate != null) {
      final predicted = store.nextCycleDate!.subtract(const Duration(days: 1));
      final cycleNotice = tz.TZDateTime(
          tz.local,
          predicted.year,
          predicted.month,
          predicted.day,
          store.reminderHour,
          store.reminderMinute);
      if (cycleNotice.isAfter(tz.TZDateTime.now(tz.local))) {
        await _plugin.zonedSchedule(
          id: 20,
          title: 'Cẩm nang chăm vợ yêu',
          body:
              'Có thể chuẩn bị sẵn vật dụng cần thiết. Mở ứng dụng để xem lịch riêng tư.',
          scheduledDate: cycleNotice,
          notificationDetails: const NotificationDetails(
              android: AndroidNotificationDetails(
                  'private_cycle', 'Nhắc lịch riêng tư',
                  channelDescription:
                      'Thông báo chu kỳ không hiển thị dữ liệu nhạy cảm',
                  importance: Importance.defaultImportance,
                  priority: Priority.defaultPriority),
              iOS: DarwinNotificationDetails(
                  presentAlert: true, presentSound: true)),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    }
    for (final entry in store.planner.where((e) {
      final group = switch (e.kind) {
        'Kỷ niệm' => 'anniversary',
        'Sức khỏe' => 'health',
        _ => 'task',
      };
      return e.notification &&
          e.date != null &&
          !e.done &&
          store.notificationEnabled(group);
    })) {
      final isAnnual = entry.repeat == 'yearly';
      final isMonthly = entry.repeat == 'monthly';
      final isDaily = entry.repeat == 'daily';
      final isWeekly = entry.repeat == 'weekly';
      final repeats = isAnnual || isMonthly || isDaily || isWeekly;
      final hour = entry.reminderHour ?? store.reminderHour;
      final minute = entry.reminderMinute ?? store.reminderMinute;
      var day = tz.TZDateTime(tz.local, entry.date!.year, entry.date!.month,
          entry.date!.day, hour, minute);
      if (repeats && !day.isAfter(now)) {
        if (isDaily) {
          day = tz.TZDateTime(
              tz.local, now.year, now.month, now.day, hour, minute);
          if (!day.isAfter(now)) day = day.add(const Duration(days: 1));
        } else if (isWeekly) {
          final daysUntil = (day.weekday - now.weekday + 7) % 7;
          day = tz.TZDateTime(
                  tz.local, now.year, now.month, now.day, hour, minute)
              .add(Duration(days: daysUntil));
          if (!day.isAfter(now)) day = day.add(const Duration(days: 7));
        } else if (isAnnual) {
          day = tz.TZDateTime(
              tz.local, now.year + 1, day.month, day.day, hour, minute);
        } else {
          var year = now.year;
          var month = now.month;
          while (true) {
            final candidate =
                tz.TZDateTime(tz.local, year, month, day.day, hour, minute);
            if (candidate.isAfter(now)) {
              day = candidate;
              break;
            }
            month++;
            if (month == 13) {
              month = 1;
              year++;
            }
          }
        }
      }
      final offsets =
          entry.kind == 'Kỷ niệm' && isAnnual ? [30, 7, 3, 1, 0] : [0];
      for (final daysBefore in offsets) {
        var target = day.subtract(Duration(days: daysBefore));
        final scheduled = tz.TZDateTime(
            tz.local, target.year, target.month, target.day, hour, minute);
        if (!scheduled.isAfter(now) && !repeats) continue;
        // Move annual pre-reminders to next year if this year's date has passed.
        if (isAnnual && !scheduled.isAfter(now)) {
          target = tz.TZDateTime(tz.local, target.year + 1, target.month,
              target.day, hour, minute);
        }
        final id = 100 +
            ((entry.id.hashCode & 0x7fffffff) % 100000) * 100 +
            daysBefore;
        final body = entry.showContent
            ? [
                if (daysBefore > 0) 'Còn $daysBefore ngày.',
                if (entry.details.trim().isNotEmpty) entry.details.trim(),
              ].join(' ')
            : 'Có lịch nhắc riêng tư';
        await _plugin.zonedSchedule(
          id: id,
          title: entry.showContent ? entry.title : 'Cẩm nang chăm vợ yêu',
          body: body,
          scheduledDate: target,
          matchDateTimeComponents: isAnnual
              ? DateTimeComponents.dateAndTime
              : isMonthly
                  ? DateTimeComponents.dayOfMonthAndTime
                  : isDaily
                      ? DateTimeComponents.time
                      : isWeekly
                          ? DateTimeComponents.dayOfWeekAndTime
                          : null,
          notificationDetails: NotificationDetails(
              android: AndroidNotificationDetails(
                  'planned_events', 'Lịch đã lên kế hoạch',
                  channelDescription:
                      'Nhắc lịch với nội dung đã nhập trong ứng dụng',
                  importance: Importance.defaultImportance,
                  priority: Priority.defaultPriority,
                  visibility: entry.showContent
                      ? NotificationVisibility.public
                      : NotificationVisibility.secret),
              iOS: const DarwinNotificationDetails(
                  presentAlert: true, presentSound: true)),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    }
  }

  void _rescheduleWeb(LocalStore store) {
    for (final timer in _webTimers) {
      timer.cancel();
    }
    _webTimers.clear();

    final now = DateTime.now();
    if (store.notificationEnabled('season')) {
      var first = DateTime(now.year, now.month, now.day, store.reminderHour,
          store.reminderMinute);
      if (!first.isAfter(now)) first = first.add(const Duration(days: 1));
      _scheduleWeb(
          10,
          'Cẩm nang chăm vợ yêu',
          'Mở cẩm nang để xem gợi ý chăm sóc theo mùa hôm nay.',
          first,
          () => _rescheduleWeb(store));
    }

    if (store.notificationEnabled('cycle') && store.nextCycleDate != null) {
      final predicted = store.nextCycleDate!.subtract(const Duration(days: 1));
      final cycleNotice = DateTime(predicted.year, predicted.month,
          predicted.day, store.reminderHour, store.reminderMinute);
      if (cycleNotice.isAfter(now)) {
        _scheduleWeb(
            20,
            'Cẩm nang chăm vợ yêu',
            'Có thể chuẩn bị sẵn vật dụng cần thiết. Mở ứng dụng để xem lịch riêng tư.',
            cycleNotice,
            () => _rescheduleWeb(store));
      }
    }

    for (final entry in store.planner.where((item) {
      final group = switch (item.kind) {
        'Kỷ niệm' => 'anniversary',
        'Sức khỏe' => 'health',
        _ => 'task',
      };
      return item.notification &&
          item.date != null &&
          !item.done &&
          store.notificationEnabled(group);
    })) {
      final isAnnual = entry.repeat == 'yearly';
      final hour = entry.reminderHour ?? store.reminderHour;
      final minute = entry.reminderMinute ?? store.reminderMinute;
      final initial = DateTime(
          entry.date!.year, entry.date!.month, entry.date!.day, hour, minute);
      final occurrence = _nextWebOccurrence(initial, now, hour, entry.repeat);
      final offsets =
          entry.kind == 'Kỷ niệm' && isAnnual ? [30, 7, 3, 1, 0] : [0];
      for (final daysBefore in offsets) {
        var target = occurrence.subtract(Duration(days: daysBefore));
        if (!target.isAfter(now)) {
          if (isAnnual) {
            final nextYearOccurrence = _nextWebOccurrence(
                DateTime(occurrence.year + 1, occurrence.month, occurrence.day,
                    hour, minute),
                now,
                hour,
                'yearly');
            target = nextYearOccurrence.subtract(Duration(days: daysBefore));
          } else {
            continue;
          }
        }
        final id = 100 +
            ((entry.id.hashCode & 0x7fffffff) % 100000) * 100 +
            daysBefore;
        final body = entry.showContent
            ? [
                if (daysBefore > 0) 'Còn $daysBefore ngày.',
                if (entry.details.trim().isNotEmpty) entry.details.trim(),
              ].join(' ')
            : 'Có lịch nhắc riêng tư';
        _scheduleWeb(
            id,
            entry.showContent ? entry.title : 'Cẩm nang chăm vợ yêu',
            body,
            target,
            () => _rescheduleWeb(store));
      }
    }
  }

  void _scheduleWeb(int id, String title, String body, DateTime when,
      VoidCallback reschedule) {
    final delay = when.difference(DateTime.now());
    if (delay.isNegative || delay == Duration.zero) return;
    _webTimers.add(Timer(delay, () async {
      try {
        await _plugin.show(
            id: id,
            title: title,
            body: body,
            notificationDetails:
                const NotificationDetails(web: WebNotificationDetails()));
      } catch (_) {}
      reschedule();
    }));
  }

  DateTime _nextWebOccurrence(
      DateTime initial, DateTime now, int hour, String repeat) {
    var year = now.year;
    var month = now.month;
    final day = initial.day;
    switch (repeat) {
      case 'daily':
        var candidate = DateTime(year, month, now.day, hour, initial.minute);
        if (!candidate.isAfter(now)) {
          candidate = candidate.add(const Duration(days: 1));
        }
        return candidate;
      case 'weekly':
        final daysUntil = (initial.weekday - now.weekday + 7) % 7;
        var candidate = DateTime(year, month, now.day, hour, initial.minute)
            .add(Duration(days: daysUntil));
        if (!candidate.isAfter(now)) {
          candidate = candidate.add(const Duration(days: 7));
        }
        return candidate;
      case 'monthly':
        while (true) {
          final lastDay = DateTime(year, month + 1, 0).day;
          final candidate = DateTime(year, month, day.clamp(1, lastDay), hour,
              initial.minute, initial.second);
          if (candidate.isAfter(now)) return candidate;
          month++;
          if (month == 13) {
            month = 1;
            year++;
          }
        }
      case 'yearly':
        while (true) {
          final lastDay = DateTime(year, initial.month + 1, 0).day;
          final candidate = DateTime(year, initial.month, day.clamp(1, lastDay),
              hour, initial.minute, initial.second);
          if (candidate.isAfter(now)) return candidate;
          year++;
        }
      default:
        return DateTime(
            initial.year, initial.month, initial.day, hour, initial.minute);
    }
  }
}
