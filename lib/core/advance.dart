import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'local_store.dart';

String dueText(DateTime due) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(due.hour)}:${two(due.minute)} · ${two(due.day)}/${two(due.month)}/${due.year}';
}

DateTime plannerStart(PlannerEntry e, LocalStore store) {
  final d = e.date!;
  return DateTime(d.year, d.month, d.day, e.reminderHour ?? store.reminderHour,
      e.reminderMinute ?? store.reminderMinute);
}

List<int> leadTimes(PlannerEntry e, DateTime due) {
  final early = e.earlyAt;
  return {
    if (e.legacyAnniversary && e.repeat == 'yearly') ...[
      43200,
      10080,
      4320,
      1440
    ],
    if (early != null && early.isBefore(due)) due.difference(early).inMinutes,
    if (e.leadMinutes > 0) e.leadMinutes,
  }.where((m) => m > 0).toList()
    ..sort((a, b) => b.compareTo(a));
}

typedef Upcoming = ({
  String key,
  DateTime due,
  String text,
  Future<void> Function() skip
});

class Advance {
  static const _channel = MethodChannel('vn.camnangchamvoyeu/advance');
  static bool get android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  static final skipped = ValueNotifier<Map<String, int>>({});
  static final upcoming = ValueNotifier<List<Upcoming>>([]);

  static Future<bool> sync(
      String group, List<Map<String, Object?>> schedules) async {
    if (!android) return false;
    try {
      for (final row in schedules) {
        row['signature'] =
            sha256.convert(utf8.encode(jsonEncode(row))).toString();
      }
      final result = await _channel.invokeMapMethod<String, int>(
          'sync', {'group': group, 'items': schedules});
      if (result == null) return false;
      skipped.value = result;
      return true;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<void> refresh() async {
    if (android) {
      try {
        skipped.value =
            await _channel.invokeMapMethod<String, int>('skipped') ?? {};
      } on MissingPluginException {
        return;
      }
    } else if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      skipped.value = {
        for (final k in prefs.getKeys().where((k) => k.startsWith('skip.')))
          k.substring(5): prefs.getInt(k) ?? 0
      };
    }
  }

  static Future<void> skip(String key, DateTime due) async {
    final time = due.millisecondsSinceEpoch;
    if (android) {
      await _channel.invokeMethod<void>('skip', {'key': key, 'due': time});
    } else if (kIsWeb) {
      await (await SharedPreferences.getInstance()).setInt('skip.$key', time);
    }
    skipped.value = {...skipped.value, key: time};
    hide(key);
  }

  static bool omitted(String key, DateTime due) =>
      skipped.value[key] == due.millisecondsSinceEpoch;
  static DateTime? nextAlarm(AlarmEntry alarm, DateTime now) {
    final due = nextOccurrence(alarm, now);
    return due != null && omitted('a:${alarm.id}', due)
        ? nextOccurrence(alarm, due)
        : due;
  }

  static void hide(String key) {
    upcoming.value = upcoming.value.where((v) => v.key != key).toList();
  }

  static void show(Upcoming item) {
    hide(item.key);
    upcoming.value = [...upcoming.value, item];
  }
}
