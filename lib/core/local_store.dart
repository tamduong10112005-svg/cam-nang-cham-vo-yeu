import 'dart:convert';
import 'dart:math';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'couple_question.dart';
import 'stored_image.dart';

@immutable
class NoteEntry {
  const NoteEntry(
      {required this.id,
      required this.title,
      required this.category,
      this.note = '',
      this.locationAddress = '',
      this.locationUrl = '',
      this.favorite = false,
      this.imagePath,
      this.updatedAt});
  final String id, title, category, note;
  final String locationAddress, locationUrl;
  final bool favorite;
  final String? imagePath;

  /// Thời điểm sửa gần nhất (ISO 8601); bản sao lưu cũ có thể không có.
  final String? updatedAt;
  NoteEntry copyWith(
          {String? title,
          String? category,
          String? note,
          String? locationAddress,
          String? locationUrl,
          bool? favorite,
          String? updatedAt}) =>
      NoteEntry(
          id: id,
          title: title ?? this.title,
          category: category ?? this.category,
          note: note ?? this.note,
          locationAddress: locationAddress ?? this.locationAddress,
          locationUrl: locationUrl ?? this.locationUrl,
          favorite: favorite ?? this.favorite,
          imagePath: imagePath,
          updatedAt: updatedAt ?? this.updatedAt);
  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'note': note,
        'locationAddress': locationAddress,
        'locationUrl': locationUrl,
        'favorite': favorite,
        'imagePath': imagePath,
        'updatedAt': updatedAt
      };
  factory NoteEntry.fromJson(Map<String, dynamic> json) => NoteEntry(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      category: json['category'] as String? ?? 'Khác',
      note: json['note'] as String? ?? '',
      locationAddress: json['locationAddress'] as String? ?? '',
      locationUrl: json['locationUrl'] as String? ?? '',
      favorite: json['favorite'] as bool? ?? false,
      imagePath: json['imagePath'] as String?,
      updatedAt: json['updatedAt'] as String?);
}

@immutable
class PlannerEntry {
  const PlannerEntry(
      {required this.id,
      required this.kind,
      required this.title,
      this.details = '',
      this.date,
      this.priority = 1,
      this.done = false,
      this.notification = false,
      this.showContent = true,
      this.repeat = 'none',
      this.earlyAt,
      this.leadMinutes = 0,
      this.legacyAnniversary = false,
      this.reminderHour,
      this.reminderMinute});
  final String id, kind, title, details;
  final DateTime? date;
  final int priority;
  final bool done, notification;
  // Bật nhắc theo lịch; showContent quyết định có hiện nội dung trên khóa máy.
  final bool showContent;
  // none, daily, weekly, monthly, or yearly.
  final String repeat;
  final int? reminderHour, reminderMinute;
  final DateTime? earlyAt;
  final int leadMinutes;
  final bool legacyAnniversary;
  PlannerEntry copyWith(
          {String? title,
          String? details,
          DateTime? date,
          int? priority,
          bool? done,
          bool? notification,
          bool? showContent,
          String? repeat,
          int? reminderHour,
          int? reminderMinute}) =>
      PlannerEntry(
          id: id,
          kind: kind,
          title: title ?? this.title,
          details: details ?? this.details,
          date: date ?? this.date,
          priority: priority ?? this.priority,
          done: done ?? this.done,
          notification: notification ?? this.notification,
          showContent: showContent ?? this.showContent,
          repeat: repeat ?? this.repeat,
          earlyAt: earlyAt,
          leadMinutes: leadMinutes,
          legacyAnniversary: legacyAnniversary,
          reminderHour: reminderHour ?? this.reminderHour,
          reminderMinute: reminderMinute ?? this.reminderMinute);
  Map<String, Object?> toJson() => {
        'id': id,
        'kind': kind,
        'title': title,
        'details': details,
        'date': date?.toIso8601String(),
        'priority': priority,
        'done': done,
        'notification': notification,
        'showContent': showContent,
        'repeat': repeat,
        'earlyAt': earlyAt?.toIso8601String(),
        'leadMinutes': leadMinutes,
        'legacyAnniversary': legacyAnniversary,
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute
      };
  factory PlannerEntry.fromJson(Map<String, dynamic> json) => PlannerEntry(
      id: json['id'] as String,
      kind: json['kind'] as String,
      title: json['title'] as String? ?? '',
      details: json['details'] as String? ?? '',
      date: DateTime.tryParse(json['date'] as String? ?? ''),
      priority: (json['priority'] as num?)?.toInt() ?? 1,
      done: json['done'] as bool? ?? false,
      notification: json['notification'] as bool? ?? false,
      showContent: json['showContent'] as bool? ?? true,
      earlyAt: DateTime.tryParse(json['earlyAt'] as String? ?? ''),
      leadMinutes: (json['leadMinutes'] as int? ?? 0).clamp(0, 1440),
      legacyAnniversary: json['legacyAnniversary'] as bool? ??
          (json['kind'] == 'Kỷ niệm' && json['repeat'] == 'yearly'),
      repeat: json['repeat'] as String? ?? 'none',
      reminderHour: (json['reminderHour'] as num?)?.toInt(),
      reminderMinute: (json['reminderMinute'] as num?)?.toInt());
}

/// Thời lượng tính bằng giây. Giá trị 0 là reo đến khi tắt.
const alarmDurations = [30, 60, 180, 300, 600, 0];
const alarmDelays = [5, 10, 15, 30];
const alarmModes = ['once', 'daily', 'weekdays', 'monthly', 'yearly'];

@immutable
class AlarmEntry {
  const AlarmEntry({
    required this.id,
    this.label = '',
    required this.hour,
    required this.minute,
    this.enabled = true,
    this.vibrate = true,
    this.soundKey = 'alarm_gentle',
    this.volume = 70,
    this.ringSeconds = 60,
    this.leadMinutes = 60,
    this.delayMinutes = 10,
    this.mode = 'daily',
    this.oneShotDate,
    this.weekdays = const [],
    this.monthDay,
    this.month,
    this.dayOfMonth,
  });
  final String id;
  final String label;

  /// once, daily, weekdays, monthly hoặc yearly.
  final String mode;
  final int hour, minute;
  final bool enabled, vibrate;
  final String soundKey;
  final int volume, ringSeconds, delayMinutes, leadMinutes;

  /// Ngày reo duy nhất dạng ISO khi [mode] là `once`.
  final String? oneShotDate;

  /// Các thứ trong tuần (1 = Thứ 2 … 7 = Chủ nhật) khi [mode] là `weekdays`.
  final List<int> weekdays;

  /// Ngày trong tháng (1–31) khi [mode] là `monthly`.
  final int? monthDay;

  /// Tháng (1–12) và ngày khi [mode] là `yearly`.
  final int? month, dayOfMonth;

  AlarmEntry copyWith({
    String? label,
    int? hour,
    int? minute,
    bool? enabled,
    bool? vibrate,
    String? soundKey,
    int? volume,
    int? ringSeconds,
    int? leadMinutes,
    int? delayMinutes,
    String? mode,
    String? oneShotDate,
    List<int>? weekdays,
    int? monthDay,
    int? month,
    int? dayOfMonth,
  }) =>
      AlarmEntry(
        id: id,
        label: label ?? this.label,
        hour: hour ?? this.hour,
        minute: minute ?? this.minute,
        enabled: enabled ?? this.enabled,
        vibrate: vibrate ?? this.vibrate,
        soundKey: soundKey ?? this.soundKey,
        volume: volume ?? this.volume,
        ringSeconds: ringSeconds ?? this.ringSeconds,
        leadMinutes: leadMinutes ?? this.leadMinutes,
        delayMinutes: delayMinutes ?? this.delayMinutes,
        mode: mode ?? this.mode,
        oneShotDate: oneShotDate ?? this.oneShotDate,
        weekdays: weekdays ?? this.weekdays,
        monthDay: monthDay ?? this.monthDay,
        month: month ?? this.month,
        dayOfMonth: dayOfMonth ?? this.dayOfMonth,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'label': label,
        'hour': hour,
        'minute': minute,
        'enabled': enabled,
        'vibrate': vibrate,
        'soundKey': soundKey,
        'volume': volume,
        'ringSeconds': ringSeconds,
        'leadMinutes': leadMinutes,
        'delayMinutes': delayMinutes,
        'mode': mode,
        'oneShotDate': oneShotDate,
        'weekdays': weekdays,
        'monthDay': monthDay,
        'month': month,
        'dayOfMonth': dayOfMonth,
      };

  factory AlarmEntry.fromJson(Map<String, dynamic> json) {
    final mode = json['mode'] as String? ?? 'daily';
    return AlarmEntry(
      id: json['id'] as String,
      label: json['label'] as String? ?? '',
      hour: ((json['hour'] as num?)?.toInt() ?? 7).clamp(0, 23),
      minute: ((json['minute'] as num?)?.toInt() ?? 0).clamp(0, 59),
      enabled: json['enabled'] as bool? ?? true,
      vibrate: json['vibrate'] as bool? ?? true,
      soundKey: json['soundKey'] as String? ?? 'alarm_gentle',
      volume: ((json['volume'] as num?)?.toInt() ?? 70).clamp(0, 100),
      leadMinutes: (json['leadMinutes'] as int? ?? 60).clamp(0, 1440),
      ringSeconds: alarmDurations.firstWhere((v) => v == json['ringSeconds'],
          orElse: () => 60),
      delayMinutes: alarmDelays.firstWhere((v) => v == json['delayMinutes'],
          orElse: () => 10),
      mode: alarmModes.contains(mode) ? mode : 'daily',
      oneShotDate: json['oneShotDate'] as String?,
      weekdays: (json['weekdays'] as List?)
              ?.map((day) => (day as num).toInt())
              .where((day) => day >= 1 && day <= 7)
              .toList() ??
          const [],
      monthDay: (json['monthDay'] as num?)?.toInt(),
      month: (json['month'] as num?)?.toInt(),
      dayOfMonth: (json['dayOfMonth'] as num?)?.toInt(),
    );
  }
}

/// Thời điểm reo kế tiếp của [alarm] tính từ [now]; `null` khi không còn lần reo.
DateTime? nextOccurrence(AlarmEntry alarm, DateTime now) {
  final hour = alarm.hour.clamp(0, 23);
  final minute = alarm.minute.clamp(0, 59);
  DateTime at(DateTime day) =>
      DateTime(day.year, day.month, day.day, hour, minute);

  switch (alarm.mode) {
    case 'once':
      final date = DateTime.tryParse(alarm.oneShotDate ?? '');
      if (date == null) return null;
      final candidate = at(date);
      return candidate.isAfter(now) ? candidate : null;
    case 'weekdays':
      final weekdays =
          alarm.weekdays.where((day) => day >= 1 && day <= 7).toSet();
      if (weekdays.isEmpty) return null;
      for (var offset = 0; offset <= 7; offset++) {
        final day = DateTime(now.year, now.month, now.day + offset);
        if (!weekdays.contains(day.weekday)) continue;
        final candidate = at(day);
        if (candidate.isAfter(now)) return candidate;
      }
      return null;
    case 'monthly':
      final monthDay = alarm.monthDay;
      if (monthDay == null) return null;
      for (var offset = 0; offset < 24; offset++) {
        final year = now.year + ((now.month - 1 + offset) ~/ 12);
        final month = ((now.month - 1 + offset) % 12) + 1;
        final lastDay = DateTime(year, month + 1, 0).day;
        final candidate =
            DateTime(year, month, monthDay.clamp(1, lastDay), hour, minute);
        if (candidate.isAfter(now)) return candidate;
      }
      return null;
    case 'yearly':
      final month = alarm.month;
      final dayOfMonth = alarm.dayOfMonth;
      if (month == null || dayOfMonth == null) return null;
      for (var offset = 0; offset <= 8; offset++) {
        final year = now.year + offset;
        final lastDay = DateTime(year, month + 1, 0).day;
        final candidate =
            DateTime(year, month, dayOfMonth.clamp(1, lastDay), hour, minute);
        if (candidate.isAfter(now)) return candidate;
      }
      return null;
    default:
      for (var offset = 0; offset <= 1; offset++) {
        final day = DateTime(now.year, now.month, now.day + offset);
        final candidate = at(day);
        if (candidate.isAfter(now)) return candidate;
      }
      return null;
  }
}

@immutable
class CycleLog {
  const CycleLog(
      {required this.id,
      required this.start,
      this.end,
      this.symptoms = '',
      this.mood = '',
      this.pain = 0});
  final String id, symptoms, mood;
  final DateTime start;
  final DateTime? end;
  final int pain;
  Map<String, Object?> toJson() => {
        'id': id,
        'start': start.toIso8601String(),
        'end': end?.toIso8601String(),
        'symptoms': symptoms,
        'mood': mood,
        'pain': pain
      };
  factory CycleLog.fromJson(Map<String, dynamic> json) => CycleLog(
      id: json['id'] as String,
      start: DateTime.parse(json['start'] as String),
      end: DateTime.tryParse(json['end'] as String? ?? ''),
      symptoms: json['symptoms'] as String? ?? '',
      mood: json['mood'] as String? ?? '',
      pain: (json['pain'] as num?)?.toInt() ?? 0);
}

@immutable
class OutingStop {
  const OutingStop({
    required this.id,
    this.tripId = '',
    required this.timeRange,
    required this.place,
    this.note = '',
    this.address = '',
    this.link = '',
    this.imagePath,
    this.cost = 0,
    this.sequence,
  });
  final String id, timeRange, place, note, address, link;
  final String tripId;
  final String? imagePath;
  final int cost;
  final int? sequence;
  OutingStop copyWith({int? sequence}) => OutingStop(
        id: id,
        tripId: tripId,
        timeRange: timeRange,
        place: place,
        note: note,
        address: address,
        link: link,
        imagePath: imagePath,
        cost: cost,
        sequence: sequence ?? this.sequence,
      );
  Map<String, Object?> toJson() => {
        'id': id,
        'tripId': tripId,
        'timeRange': timeRange,
        'place': place,
        'note': note,
        'address': address,
        'link': link,
        'imagePath': imagePath,
        'cost': cost,
        'sequence': sequence,
      };
  factory OutingStop.fromJson(Map<String, dynamic> json) => OutingStop(
        id: json['id'] as String,
        tripId: json['tripId'] as String? ?? '',
        timeRange: json['timeRange'] as String? ?? '',
        place: json['place'] as String? ?? '',
        note: json['note'] as String? ?? '',
        address: json['address'] as String? ?? '',
        link: json['link'] as String? ?? '',
        imagePath: json['imagePath'] as String?,
        cost: (json['cost'] as num?)?.toInt() ?? 0,
        sequence: (json['sequence'] as num?)?.toInt(),
      );
}

@immutable
class OutingTrip {
  const OutingTrip(
      {required this.id, required this.name, this.sequence, this.date});
  final String id, name;
  final int? sequence;
  final DateTime? date;
  OutingTrip copyWith({String? name, int? sequence, DateTime? date}) =>
      OutingTrip(
          id: id,
          name: name ?? this.name,
          sequence: sequence ?? this.sequence,
          date: date ?? this.date);
  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'sequence': sequence,
        'date': date?.toIso8601String()
      };
  factory OutingTrip.fromJson(Map<String, dynamic> json) => OutingTrip(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      sequence: (json['sequence'] as num?)?.toInt(),
      date: DateTime.tryParse(json['date'] as String? ?? ''));
}

/// Bóc tiền tố `enc1:` của dữ liệu mã hóa và trả về 3 phần base64
/// (nonce, cipherText, mac); trả về danh sách rỗng nếu chuỗi chưa mã hóa.
@visibleForTesting
List<String> splitEncryptedPayload(String encoded) {
  if (!encoded.startsWith('enc1:')) return const [];
  final parts = encoded.substring(5).split(':');
  if (parts.length != 3) {
    throw const FormatException('Dữ liệu mã hóa không hợp lệ.');
  }
  return parts;
}

class LocalStore extends ChangeNotifier {
  static const _notesKey = 'notes.v1',
      _coupleQuestionsKey = 'coupleQuestions.v1',
      _plannerKey = 'planner.v1',
      _outingsKey = 'outings.v1',
      _outingTripsKey = 'outingTrips.v1',
      _cyclesKey = 'cycles.v1',
      _alarmsKey = 'alarms.v1';
  static const _cycleStartKey = 'cycle.start.v1',
      _cycleLengthKey = 'cycle.length.v1',
      _nicknameKey = 'wife.nickname.v1';
  static const _seasonKey = 'season.months.v1',
      _reminderKey = 'reminders.enabled.v1',
      _reminderTimeKey = 'reminders.time.v1';
  static const _pinKey = 'security.pinHash.v1',
      _bioKey = 'security.biometric.v1';
  static const _secureKeyName = 'loveCare.dataKey.v1',
      _privateKey = 'private.settings.enc.v1';
  final _secureStorage = const FlutterSecureStorage();
  final _cipher = AesGcm.with256bits();
  late SharedPreferences _prefs;
  late SecretKey _dataKey;
  Map<String, dynamic> _private = {};
  final Set<String> _decodeFailures = {};
  List<NoteEntry> _notes = [];
  List<CoupleQuestion> _coupleQuestions = [];
  Future<void> _coupleQuestionWrites = Future.value();
  List<PlannerEntry> _planner = [];
  List<OutingStop> _outings = [];
  List<OutingTrip> _outingTrips = [];
  List<CycleLog> _cycles = [];
  List<AlarmEntry> _alarms = [];
  List<NoteEntry> get notes => List.unmodifiable(_notes);
  List<CoupleQuestion> get coupleQuestions =>
      List.unmodifiable(_coupleQuestions);
  List<PlannerEntry> get planner => List.unmodifiable(_planner);
  List<OutingStop> get outings => List.unmodifiable(_outings);
  List<OutingStop> orderedOutingStops(String tripId) =>
      _outings.where((stop) => stop.tripId == tripId).toList()
        ..sort((a, b) {
          if (a.sequence != null && b.sequence != null) {
            return a.sequence!.compareTo(b.sequence!);
          }
          final aOrder = int.tryParse(a.id);
          final bOrder = int.tryParse(b.id);
          if (aOrder != null && bOrder != null) {
            return aOrder.compareTo(bOrder);
          }
          return a.id.compareTo(b.id);
        });
  List<OutingTrip> get outingTrips => List.unmodifiable(_outingTrips);
  List<CycleLog> get cycles => List.unmodifiable(_cycles);
  List<AlarmEntry> get alarms => List.unmodifiable(_alarms);

  /// Khóa dữ liệu không đọc được ở lần khởi tạo gần nhất; rỗng nghĩa là sạch.
  Set<String> get decodeFailures => Set.unmodifiable(_decodeFailures);
  String get alarmSound => _private['alarmSound'] as String? ?? 'alarm_gentle';
  int get alarmVolume => (_private['alarmVolume'] as num?)?.toInt() ?? 70;
  DateTime? get lastUpdateCheck =>
      DateTime.tryParse(_private['updateLastCheck'] as String? ?? '');
  bool get autoUpdateCheck => _private['autoUpdateCheck'] as bool? ?? true;
  String get personalPeriodSymptoms =>
      _private['personalPeriodSymptoms'] as String? ?? '';
  String get personalPeriodCare =>
      _private['personalPeriodCare'] as String? ?? '';

  Future<void> savePersonalPeriodNotes(String symptoms, String care) async {
    _private['personalPeriodSymptoms'] = symptoms.trim();
    _private['personalPeriodCare'] = care.trim();
    await _savePrivate();
    notifyListeners();
  }

  DateTime? get cycleStart =>
      DateTime.tryParse(_private['cycleStart'] as String? ?? '');
  int get cycleLength => (_private['cycleLength'] as num?)?.toInt() ?? 28;

  /// Độ dài trung bình tính từ khoảng cách giữa các kỳ gần nhất.
  ///
  /// Cần ít nhất 2 kỳ; thiếu dữ liệu thì dùng [cycleLength]. Khoảng cách
  /// ngoài 15–60 ngày bị bỏ qua để tránh một lần nhập sai làm lệch dự đoán.
  int get averageCycleLength {
    final starts = _cycles
        .map((log) => DateTime(log.start.year, log.start.month, log.start.day))
        .toList()
      ..sort();
    if (starts.length < 2) return cycleLength;
    final gaps = <int>[];
    for (var i = 1; i < starts.length; i++) {
      final gap = starts[i].difference(starts[i - 1]).inDays;
      if (gap >= 15 && gap <= 60) gaps.add(gap);
    }
    if (gaps.isEmpty) return cycleLength;
    final average = gaps.reduce((a, b) => a + b) / gaps.length;
    return average.round().clamp(21, 45);
  }

  DateTime? get nextCycleDate {
    final start = cycleStart;
    if (start == null) return null;
    final length = averageCycleLength;
    final today =
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    var next = DateTime(start.year, start.month, start.day + length);
    while (next.isBefore(today)) {
      next = DateTime(next.year, next.month, next.day + length);
    }
    return next;
  }

  /// Rụng trứng ước tính ≈ kỳ tiếp theo − 14 ngày (chỉ để tham khảo).
  DateTime? get predictedOvulation =>
      nextCycleDate?.subtract(const Duration(days: 14));

  /// Cửa sổ tham khảo dễ thụ thai: quanh ngày rụng trứng ±2 ngày.
  ({DateTime start, DateTime end})? get fertileWindow {
    final ovulation = predictedOvulation;
    if (ovulation == null) return null;
    return (
      start: ovulation.subtract(const Duration(days: 2)),
      end: ovulation.add(const Duration(days: 2))
    );
  }

  int? get daysUntilNextCycle {
    final next = nextCycleDate;
    if (next == null) return null;
    final today =
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    return next.difference(today).inDays;
  }

  String get nickname => _private['nickname'] as String? ?? '';
  int get themeColorValue =>
      (_private['themeColor'] as num?)?.toInt() ?? 0xFFB85F7D;
  int get textColorValue =>
      (_private['textColor'] as num?)?.toInt() ?? 0xFF342630;
  String get fontFamily => _private['fontFamily'] as String? ?? 'Roboto';
  String? get wallpaperPath => _private['wallpaperPath'] as String?;
  String get themeModeSetting {
    final value = _private['themeMode'] as String?;
    return const {'light', 'dark'}.contains(value) ? value! : 'light';
  }

  String get homeGreeting =>
      _private['homeGreeting'] as String? ?? 'Hôm nay yêu nàng nhé';
  static const defaultDailyMessages = [
    'Lắng nghe nàng bằng cả sự chú tâm.',
    'Chúc bé yêu một ngày thật nhẹ nhàng và nhiều niềm vui.',
    'Hôm nay em cảm thấy thế nào? Anh luôn sẵn lòng lắng nghe.',
    'Nhớ uống nước và dành chút thời gian nghỉ ngơi nhé, bé yêu.',
    'Cảm ơn em vì đã làm những ngày bình thường trở nên đặc biệt.',
  ];
  List<String> get dailyMessages {
    final saved =
        (_private['dailyMessages'] as List?)?.whereType<String>().toList();
    return saved == null || saved.isEmpty
        ? List<String>.from(defaultDailyMessages)
        : saved;
  }

  String get dailyMessage {
    final messages = dailyMessages;
    if (messages.isEmpty) return defaultDailyMessages.first;
    final saved = _private['dailyMessage'] as String?;
    return saved != null && messages.contains(saved) ? saved : messages.first;
  }

  bool get hasPin => _prefs.getString(_pinKey) != null;
  String? get pinHash => _prefs.getString(_pinKey);
  bool get biometricEnabled => _prefs.getBool(_bioKey) ?? false;
  static const _notificationGroups = [
    'season',
    'cycle',
    'anniversary',
    'health',
    'task'
  ];
  bool notificationEnabled(String group) =>
      _prefs.getBool('notifications.$group.v1') ??
      ((group == 'season' || group == 'cycle')
          ? (_prefs.getBool(_reminderKey) ?? false)
          : false);
  Map<String, bool> get notificationSettings => {
        for (final group in _notificationGroups)
          group: notificationEnabled(group)
      };
  bool get remindersEnabled => _notificationGroups.any(notificationEnabled);
  int get reminderHour => _prefs.getInt(_reminderTimeKey) ?? 20;
  int get reminderMinute => _prefs.getInt('reminders.minute.v1') ?? 0;
  List<int> get seasonMonths =>
      _prefs.getStringList(_seasonKey)?.map(int.parse).toList() ??
      [5, 6, 7, 8, 9, 10];

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    var keyText = await _secureStorage.read(key: _secureKeyName);
    if (keyText == null) {
      final generated = await _cipher.newSecretKey();
      final keyBytes = await generated.extractBytes();
      keyText = base64Encode(keyBytes);
      await _secureStorage.write(key: _secureKeyName, value: keyText);
    }
    _dataKey = SecretKey(base64Decode(keyText));
    final pending = _prefs.getString(_restoreKey);
    if (pending != null) {
      await _rollback(
          jsonDecode(await _decrypt(pending)) as Map<String, dynamic>);
    }
    final settings = await _readSecureValue(_privateKey);
    if (settings != null) {
      _private = Map<String, dynamic>.from(jsonDecode(settings) as Map);
    }
    final today = DateTime.now();
    final dateKey = '${today.year}-${today.month}-${today.day}';
    if (_private['dailyMessageDate'] != dateKey ||
        !dailyMessages.contains(_private['dailyMessage'])) {
      final messages = dailyMessages;
      _private['dailyMessageDate'] = dateKey;
      _private['dailyMessage'] = messages[Random().nextInt(messages.length)];
      await _savePrivate();
    }
    final legacyStart = _prefs.getString(_cycleStartKey);
    final legacyLength = _prefs.getInt(_cycleLengthKey);
    final legacyNickname = _prefs.getString(_nicknameKey);
    _private['cycleStart'] ??= legacyStart;
    _private['cycleLength'] ??= legacyLength;
    _private['nickname'] ??= legacyNickname;
    await _prefs.remove(_cycleStartKey);
    await _prefs.remove(_cycleLengthKey);
    await _prefs.remove(_nicknameKey);
    await _savePrivate();
    _notes = (await _decodeList(_notesKey, NoteEntry.fromJson)) ?? _notes;
    _coupleQuestions =
        (await _decodeList(_coupleQuestionsKey, CoupleQuestion.fromJson)) ??
            _coupleQuestions;
    _planner =
        (await _decodeList(_plannerKey, PlannerEntry.fromJson)) ?? _planner;
    _outings =
        (await _decodeList(_outingsKey, OutingStop.fromJson)) ?? _outings;
    _outingTrips = (await _decodeList(_outingTripsKey, OutingTrip.fromJson)) ??
        _outingTrips;
    if (_outingTrips.isEmpty && _outings.isNotEmpty) {
      const legacyId = 'legacy-outing-plan';
      _outingTrips = const [OutingTrip(id: legacyId, name: 'Chuyến đi đã lưu')];
      _outings = _outings
          .map((stop) => OutingStop(
                id: stop.id,
                tripId: legacyId,
                timeRange: stop.timeRange,
                place: stop.place,
                note: stop.note,
                address: stop.address,
                link: stop.link,
                imagePath: stop.imagePath,
                cost: stop.cost,
              ))
          .toList();
      await _saveList(_outingTripsKey, _outingTrips, (e) => e.toJson());
      await _saveList(_outingsKey, _outings, (e) => e.toJson());
    }
    _cycles = (await _decodeList(_cyclesKey, CycleLog.fromJson)) ?? _cycles;
    _alarms = (await _decodeList(_alarmsKey, AlarmEntry.fromJson)) ?? _alarms;
    if (_cycles.isEmpty && cycleStart != null) {
      _cycles = [
        CycleLog(
            id: cycleStart!.millisecondsSinceEpoch.toString(),
            start: cycleStart!)
      ];
      await _saveList(_cyclesKey, _cycles, (e) => e.toJson());
    }
  }

  Future<String> _encrypt(String clear) async {
    final box = await _cipher.encryptString(clear, secretKey: _dataKey);
    return 'enc1:${base64Encode(box.nonce)}:${base64Encode(box.cipherText)}:${base64Encode(box.mac.bytes)}';
  }

  Future<String> _decrypt(String encoded) async {
    final parts = splitEncryptedPayload(encoded);
    if (parts.isEmpty) return encoded;
    final box = SecretBox(base64Decode(parts[1]),
        nonce: base64Decode(parts[0]), mac: Mac(base64Decode(parts[2])));
    return _cipher.decryptString(box, secretKey: _dataKey);
  }

  Future<String?> _readSecureValue(String key) async {
    final raw = await _secureStorage.read(key: key);
    return raw == null ? null : _decrypt(raw);
  }

  Future<List<T>?> _decodeList<T>(
      String key, T Function(Map<String, dynamic>) parse) async {
    final raw = _prefs.getString(key);
    if (raw == null) return [];
    try {
      final clear = await _decrypt(raw);
      final items = (jsonDecode(clear) as List)
          .map((e) => parse(Map<String, dynamic>.from(e as Map)))
          .toList();
      if (!raw.startsWith('enc1:')) await _writeEncryptedPreference(key, clear);
      return items;
    } catch (error) {
      // Không xóa dữ liệu đã lưu: chỉ ghi nhận lỗi để giao diện báo người dùng.
      _decodeFailures.add(key);
      debugPrint('Không đọc được dữ liệu $key: $error');
      return null;
    }
  }

  Future<void> _writeEncryptedPreference(String key, String clear) async =>
      _prefs.setString(key, await _encrypt(clear));
  Future<void> _savePrivate() async => _secureStorage.write(
      key: _privateKey, value: await _encrypt(jsonEncode(_private)));
  Future<void> _saveList<T>(String key, List<T> values,
      Map<String, Object?> Function(T) toJson) async {
    await _writeEncryptedPreference(
        key, jsonEncode(values.map(toJson).toList()));
    notifyListeners();
  }

  Future<void> saveEntry(NoteEntry entry) async {
    final saved = entry.copyWith(updatedAt: DateTime.now().toIso8601String());
    final i = _notes.indexWhere((e) => e.id == saved.id);
    if (i < 0) {
      _notes = [saved, ..._notes];
    } else {
      _notes[i] = saved;
    }
    await _saveList(_notesKey, _notes, (e) => e.toJson());
  }

  Future<void> deleteEntry(String id) async {
    final existing = _notes.where((e) => e.id == id).firstOrNull;
    if (existing?.imagePath != null) await deleteImage(existing!.imagePath!);
    _notes.removeWhere((e) => e.id == id);
    await _saveList(_notesKey, _notes, (e) => e.toJson());
  }

  Future<void> saveCoupleQuestion(CoupleQuestion question) =>
      _editCoupleQuestions((questions) {
        final index = questions.indexWhere((item) => item.id == question.id);
        if (index < 0) {
          questions.insert(0, question);
        } else {
          questions[index] = question;
        }
      });

  Future<void> deleteCoupleQuestion(String id) =>
      _editCoupleQuestions((questions) {
        questions.removeWhere((question) => question.id == id);
      });

  Future<void> _editCoupleQuestions(void Function(List<CoupleQuestion>) edit) {
    final write = _coupleQuestionWrites.then((_) async {
      if (_decodeFailures.contains(_coupleQuestionsKey)) {
        throw StateError('Không đọc được các câu hỏi đã lưu.');
      }
      final updated = [..._coupleQuestions];
      edit(updated);
      await _writeCoupleQuestions(updated);
      notifyListeners();
    });
    _coupleQuestionWrites = write.then<void>((_) {}, onError: (Object _) {});
    return write;
  }

  Future<void> _writeCoupleQuestions(List<CoupleQuestion> questions) async {
    final encoded = await _encrypt(
        jsonEncode(questions.map((question) => question.toJson()).toList()));
    if (!await _prefs.setString(_coupleQuestionsKey, encoded)) {
      throw StateError('Chưa lưu được câu hỏi.');
    }
    _coupleQuestions = questions;
    _decodeFailures.remove(_coupleQuestionsKey);
  }

  Future<String> saveImageBytes(List<int> bytes) => saveStoredImage(bytes);

  Future<void> deleteImage(String path) => deleteStoredImage(path);

  Future<void> saveOutingStop(OutingStop stop) async {
    final i = _outings.indexWhere((e) => e.id == stop.id);
    if (i < 0) {
      final sameTrip = _outings.where((e) => e.tripId == stop.tripId).toList()
        ..sort((a, b) {
          if (a.sequence != null && b.sequence != null) {
            return a.sequence!.compareTo(b.sequence!);
          }
          return a.id.compareTo(b.id);
        });
      if (sameTrip.any((e) => e.sequence != null)) {
        final maxOrder = sameTrip.fold<int>(
            -1,
            (value, item) => item.sequence == null || item.sequence! <= value
                ? value
                : item.sequence!);
        _outings = [..._outings, stop.copyWith(sequence: maxOrder + 1)];
      } else {
        final positions = {
          for (var n = 0; n < sameTrip.length; n++) sameTrip[n].id: n
        };
        _outings = [
          for (final item in _outings)
            if (positions.containsKey(item.id))
              item.copyWith(sequence: positions[item.id])
            else
              item,
          stop.copyWith(sequence: sameTrip.length),
        ];
      }
    } else {
      _outings[i] = stop;
    }
    await _saveList(_outingsKey, _outings, (e) => e.toJson());
  }

  Future<void> saveOutingTrip(OutingTrip trip) async {
    final i = _outingTrips.indexWhere((e) => e.id == trip.id);
    if (i < 0) {
      final ordered = [..._outingTrips]..sort((a, b) {
          if (a.sequence != null && b.sequence != null) {
            return a.sequence!.compareTo(b.sequence!);
          }
          return a.id.compareTo(b.id);
        });
      if (ordered.any((item) => item.sequence != null)) {
        final maxOrder = ordered.fold<int>(
            -1,
            (value, item) => item.sequence == null || item.sequence! <= value
                ? value
                : item.sequence!);
        _outingTrips = [..._outingTrips, trip.copyWith(sequence: maxOrder + 1)];
      } else {
        final positions = {
          for (var n = 0; n < ordered.length; n++) ordered[n].id: n
        };
        _outingTrips = [
          for (final item in _outingTrips)
            positions.containsKey(item.id)
                ? item.copyWith(sequence: positions[item.id])
                : item,
          trip.copyWith(sequence: ordered.length),
        ];
      }
    } else {
      _outingTrips[i] = trip;
    }
    await _saveList(_outingTripsKey, _outingTrips, (e) => e.toJson());
  }

  Future<void> deleteOutingTrip(String id) async {
    final removed = _outings.where((e) => e.tripId == id).toList();
    for (final stop in removed) {
      if (stop.imagePath != null) await deleteImage(stop.imagePath!);
    }
    _outings.removeWhere((e) => e.tripId == id);
    _outingTrips.removeWhere((e) => e.id == id);
    await _saveList(_outingsKey, _outings, (e) => e.toJson());
    await _saveList(_outingTripsKey, _outingTrips, (e) => e.toJson());
  }

  Future<void> deleteOutingStop(String id) async {
    final stop = _outings.where((e) => e.id == id).firstOrNull;
    if (stop?.imagePath != null) await deleteImage(stop!.imagePath!);
    _outings.removeWhere((e) => e.id == id);
    await _saveList(_outingsKey, _outings, (e) => e.toJson());
  }

  Future<void> savePlanner(PlannerEntry item) async {
    final i = _planner.indexWhere((e) => e.id == item.id);
    if (i < 0) {
      _planner = [item, ..._planner];
    } else {
      _planner[i] = item;
    }
    await _saveList(_plannerKey, _planner, (e) => e.toJson());
  }

  Future<void> deletePlanner(String id) async {
    _planner.removeWhere((e) => e.id == id);
    await _saveList(_plannerKey, _planner, (e) => e.toJson());
  }

  Future<void> saveAlarm(AlarmEntry alarm) async {
    final index = _alarms.indexWhere((e) => e.id == alarm.id);
    if (index < 0) {
      _alarms = [..._alarms, alarm];
    } else {
      _alarms[index] = alarm;
    }
    _alarms.sort(
        (a, b) => (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute));
    await _saveList(_alarmsKey, _alarms, (e) => e.toJson());
  }

  Future<void> deleteAlarm(String id) async {
    _alarms.removeWhere((e) => e.id == id);
    await _saveList(_alarmsKey, _alarms, (e) => e.toJson());
  }

  Future<void> setAlarmEnabled(String id, bool enabled) async {
    final index = _alarms.indexWhere((e) => e.id == id);
    if (index < 0) return;
    _alarms[index] = _alarms[index].copyWith(enabled: enabled);
    await _saveList(_alarmsKey, _alarms, (e) => e.toJson());
  }

  Future<void> saveAlarmDefaults({String? soundKey, int? volume}) async {
    if (soundKey != null) _private['alarmSound'] = soundKey;
    if (volume != null) _private['alarmVolume'] = volume.clamp(0, 100);
    await _savePrivate();
    notifyListeners();
  }

  Future<void> saveAutoUpdateCheck(bool value) async {
    _private['autoUpdateCheck'] = value;
    await _savePrivate();
    notifyListeners();
  }

  Future<void> markUpdateChecked() async {
    _private['updateLastCheck'] = DateTime.now().toIso8601String();
    await _savePrivate();
  }

  Future<void> saveCycle(DateTime? start, int length) async {
    if (start == null) {
      _private.remove('cycleStart');
    } else {
      final day = DateTime(start.year, start.month, start.day);
      _private['cycleStart'] = day.toIso8601String();
      if (!_cycles.any((e) =>
          e.start.year == day.year &&
          e.start.month == day.month &&
          e.start.day == day.day)) {
        _cycles.add(
            CycleLog(id: day.millisecondsSinceEpoch.toString(), start: day));
        _cycles.sort((a, b) => b.start.compareTo(a.start));
        await _saveList(_cyclesKey, _cycles, (e) => e.toJson());
      }
    }
    _private['cycleLength'] = length.clamp(21, 45).toInt();
    await _savePrivate();
    notifyListeners();
  }

  Future<void> saveCycleLog(CycleLog log) async {
    final i = _cycles.indexWhere((e) => e.id == log.id);
    if (i < 0) {
      _cycles = [log, ..._cycles];
    } else {
      _cycles[i] = log;
    }
    _cycles.sort((a, b) => b.start.compareTo(a.start));
    await _saveList(_cyclesKey, _cycles, (e) => e.toJson());
  }

  Future<void> deleteCycle(String id) async {
    final removed = _cycles.where((e) => e.id == id).firstOrNull;
    _cycles.removeWhere((e) => e.id == id);
    if (removed != null && removed.start == cycleStart) {
      if (_cycles.isEmpty) {
        _private.remove('cycleStart');
      } else {
        _private['cycleStart'] = _cycles.first.start.toIso8601String();
      }
      await _savePrivate();
    }
    await _saveList(_cyclesKey, _cycles, (e) => e.toJson());
  }

  Future<void> saveNickname(String value) async {
    _private['nickname'] = value.trim();
    await _savePrivate();
    notifyListeners();
  }

  Future<void> saveThemeColor(int value) async {
    _private['themeColor'] = value;
    await _savePrivate();
    notifyListeners();
  }

  Future<void> saveTextColor(int value) async {
    _private['textColor'] = value;
    await _savePrivate();
    notifyListeners();
  }

  Future<void> saveFontFamily(String value) async {
    _private['fontFamily'] = value;
    await _savePrivate();
    notifyListeners();
  }

  Future<void> saveWallpaper(List<int>? bytes) async {
    final previous = wallpaperPath;
    final next = bytes == null ? null : await saveImageBytes(bytes);
    if (next == null) {
      _private.remove('wallpaperPath');
    } else {
      _private['wallpaperPath'] = next;
    }
    try {
      await _savePrivate();
    } catch (_) {
      if (previous != null) _private['wallpaperPath'] = previous;
      if (previous == null) _private.remove('wallpaperPath');
      if (next != null) await deleteImage(next);
      rethrow;
    }
    notifyListeners();
    if (previous != null && previous != next) await deleteImage(previous);
  }

  Future<void> saveThemeMode(String value) async {
    _private['themeMode'] =
        const {'light', 'dark'}.contains(value) ? value : 'light';
    await _savePrivate();
    notifyListeners();
  }

  Future<void> saveDailyContent(String greeting, List<String> messages) async {
    final clean =
        messages.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    _private['homeGreeting'] =
        greeting.trim().isEmpty ? 'Hôm nay yêu nàng nhé' : greeting.trim();
    _private['dailyMessages'] =
        clean.isEmpty ? List<String>.from(defaultDailyMessages) : clean;
    if (!dailyMessages.contains(_private['dailyMessage'])) {
      final today = DateTime.now();
      _private['dailyMessageDate'] =
          '${today.year}-${today.month}-${today.day}';
      _private['dailyMessage'] =
          dailyMessages[Random().nextInt(dailyMessages.length)];
    }
    await _savePrivate();
    notifyListeners();
  }

  Future<void> saveSeasonMonths(List<int> months) async {
    await _prefs.setStringList(
        _seasonKey, months.map((e) => e.toString()).toList());
    notifyListeners();
  }

  Future<void> saveReminderSettings(bool enabled, int hour) async {
    await saveNotificationGroup('season', enabled);
    await saveReminderHour(hour);
  }

  Future<void> saveNotificationGroup(String group, bool enabled) async {
    if (!_notificationGroups.contains(group)) return;
    // Keep legacy group defaults independent when a different group is enabled.
    for (final item in ['cycle', 'season']) {
      final key = 'notifications.$item.v1';
      if (!_prefs.containsKey(key)) {
        await _prefs.setBool(key, notificationEnabled(item));
      }
    }
    await _prefs.setBool('notifications.$group.v1', enabled);
    await _prefs.setBool(
        _reminderKey,
        _notificationGroups.any(
            (item) => item == group ? enabled : notificationEnabled(item)));
    notifyListeners();
  }

  Future<void> saveReminderHour(int hour) async {
    await _prefs.setInt(_reminderTimeKey, hour.clamp(0, 23));
    notifyListeners();
  }

  Future<void> saveReminderTime(int hour, int minute) async {
    await _prefs.setInt(_reminderTimeKey, hour.clamp(0, 23));
    await _prefs.setInt('reminders.minute.v1', minute.clamp(0, 59));
    notifyListeners();
  }

  Future<void> reorderOutingStops(
      String tripId, List<String> orderedIds) async {
    final positions = {
      for (var i = 0; i < orderedIds.length; i++) orderedIds[i]: i
    };
    _outings = _outings
        .map((stop) => stop.tripId == tripId && positions.containsKey(stop.id)
            ? stop.copyWith(sequence: positions[stop.id])
            : stop)
        .toList();
    await _saveList(_outingsKey, _outings, (e) => e.toJson());
  }

  Future<void> reorderOutingTrips(List<String> orderedIds) async {
    final positions = {
      for (var i = 0; i < orderedIds.length; i++) orderedIds[i]: i
    };
    _outingTrips = _outingTrips
        .map((trip) => positions.containsKey(trip.id)
            ? trip.copyWith(sequence: positions[trip.id])
            : trip)
        .toList();
    await _saveList(_outingTripsKey, _outingTrips, (e) => e.toJson());
  }

  Future<void> savePinHash(String? hash) async {
    if (hash == null) {
      await _prefs.remove(_pinKey);
      await _prefs.setBool(_bioKey, false);
    } else {
      await _prefs.setString(_pinKey, hash);
    }
    notifyListeners();
  }

  Future<void> setBiometricEnabled(bool value) async {
    await _prefs.setBool(_bioKey, value);
    notifyListeners();
  }

  Future<Map<String, Object?>> exportData({String? appVersion}) async {
    final exportedNotes = <Map<String, Object?>>[];
    for (final note in _notes) {
      final item = note.toJson()..remove('imagePath');
      if (note.imagePath != null) {
        final bytes = await readStoredImage(note.imagePath!);
        if (bytes != null) item['imageBytes'] = base64Encode(bytes);
      }
      exportedNotes.add(item);
    }
    final exportedOutings = <Map<String, Object?>>[];
    for (final stop in _outings) {
      final item = stop.toJson()..remove('imagePath');
      if (stop.imagePath != null) {
        final bytes = await readStoredImage(stop.imagePath!);
        if (bytes != null) item['imageBytes'] = base64Encode(bytes);
      }
      exportedOutings.add(item);
    }
    return {
      'format': 'love-care-backup-v1',
      'exportedAt': DateTime.now().toIso8601String(),
      if (appVersion != null) 'appVersion': appVersion,
      'notes': exportedNotes,
      'coupleQuestions': _coupleQuestions.map((e) => e.toJson()).toList(),
      'planner': _planner.map((e) => e.toJson()).toList(),
      'outings': exportedOutings,
      'outingTrips': _outingTrips.map((e) => e.toJson()).toList(),
      'cycles': _cycles.map((e) => e.toJson()).toList(),
      'alarms': _alarms.map((e) => e.toJson()).toList(),
      'settings': {
        'cycleStart': cycleStart?.toIso8601String(),
        'cycleLength': cycleLength,
        'nickname': nickname,
        'themeColor': themeColorValue,
        'textColor': textColorValue,
        'fontFamily': fontFamily,
        'themeMode': themeModeSetting,
        'homeGreeting': homeGreeting,
        'dailyMessages': dailyMessages,
        'seasonMonths': seasonMonths,
        'remindersEnabled': remindersEnabled,
        'notificationSettings': notificationSettings,
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute,
        'alarmSound': alarmSound,
        'alarmVolume': alarmVolume,
        'personalPeriodSymptoms': personalPeriodSymptoms,
        'personalPeriodCare': personalPeriodCare,
        'autoUpdateCheck': autoUpdateCheck,
        'updateLastCheck': lastUpdateCheck?.toIso8601String()
      },
    };
  }

  static const _restoreKey = 'restore.pending.v1';
  bool _restoring = false;

  Future<void> _put(String key, Object? value) async {
    final ok = await switch (value) {
      null => _prefs.remove(key),
      int v => _prefs.setInt(key, v),
      bool v => _prefs.setBool(key, v),
      String v => _prefs.setString(key, v),
      List v => _prefs.setStringList(key, v.cast<String>()),
      _ => throw StateError('Kiểu dữ liệu không hợp lệ'),
    };
    if (!ok) throw StateError('Không ghi được dữ liệu $key');
  }

  Future<void> _rollback(Map<String, dynamic> old) async {
    // Free space before replacing large lists on quota-limited browsers.
    for (final key in old.keys.where((key) => key != _privateKey)) {
      await _put(key, null);
    }
    for (final item in old.entries) {
      if (item.key == _privateKey) {
        await _secureStorage.write(
            key: _privateKey, value: item.value as String?);
      } else if (item.value != null) {
        await _put(item.key, item.value);
      }
    }
    await _put(_restoreKey, null);
  }

  Future<void> importData(Map<String, dynamic> data) async {
    if (_restoring || _prefs.containsKey(_restoreKey)) {
      throw StateError('Chưa hoàn tất lần khôi phục trước.');
    }
    _restoring = true;
    try {
      await _coupleQuestionWrites;
      await _importData(data);
    } finally {
      _restoring = false;
    }
  }

  Future<void> _importData(Map<String, dynamic> data) async {
    if (data['format'] != 'love-care-backup-v1') {
      throw const FormatException('Tệp sao lưu không đúng định dạng.');
    }

    List<Map<String, dynamic>> readRaw(String key) {
      final raw = data[key];
      if (raw == null) return [];
      if (raw is! List) {
        throw const FormatException('Tệp sao lưu không đúng định dạng.');
      }
      final items = <Map<String, dynamic>>[];
      for (final item in raw) {
        if (item is! Map) {
          throw const FormatException('Tệp sao lưu không đúng định dạng.');
        }
        items.add(Map<String, dynamic>.from(item));
      }
      return items;
    }

    List<int>? decodeImage(Object? value) {
      if (value == null) return null;
      if (value is! String) {
        throw const FormatException('Ảnh trong bản sao lưu không hợp lệ.');
      }
      try {
        return base64Decode(value);
      } on FormatException {
        throw const FormatException('Ảnh trong bản sao lưu không hợp lệ.');
      }
    }

    // 1. Đọc và kiểm tra mọi danh sách trong bộ nhớ, không chạm dữ liệu cũ.
    final noteImages = <String, List<int>>{};
    final notes = <NoteEntry>[];
    for (final item in readRaw('notes')) {
      item.remove('imagePath');
      final bytes = decodeImage(item.remove('imageBytes'));
      final parsed = NoteEntry.fromJson(item);
      if (bytes != null) noteImages[parsed.id] = bytes;
      notes.add(parsed);
    }

    final outingImages = <String, List<int>>{};
    final outings = <OutingStop>[];
    for (final item in readRaw('outings')) {
      item.remove('imagePath');
      final bytes = decodeImage(item.remove('imageBytes'));
      final parsed = OutingStop.fromJson(item);
      if (bytes != null) outingImages[parsed.id] = bytes;
      outings.add(parsed);
    }

    final planner = readRaw('planner').map(PlannerEntry.fromJson).toList();
    final questions =
        readRaw('coupleQuestions').map(CoupleQuestion.fromJson).toList();
    var trips = readRaw('outingTrips').map(OutingTrip.fromJson).toList();
    final cycles = readRaw('cycles').map(CycleLog.fromJson).toList();
    final alarms = readRaw('alarms').map(AlarmEntry.fromJson).toList();

    final settings = data['settings'] is Map
        ? Map<String, dynamic>.from(data['settings'] as Map)
        : <String, dynamic>{};
    final privateSettings = <String, dynamic>{
      if (wallpaperPath != null) 'wallpaperPath': wallpaperPath,
      'cycleStart': settings['cycleStart'] is String
          ? settings['cycleStart'] as String
          : null,
      'cycleLength': settings['cycleLength'] is num
          ? (settings['cycleLength'] as num).toInt()
          : 28,
      'nickname':
          settings['nickname'] is String ? settings['nickname'] as String : '',
      'themeColor': settings['themeColor'] is num
          ? (settings['themeColor'] as num).toInt()
          : 0xFFB85F7D,
      'textColor': settings['textColor'] is num
          ? (settings['textColor'] as num).toInt()
          : 0xFF342630,
      'fontFamily': settings['fontFamily'] is String
          ? settings['fontFamily'] as String
          : 'Roboto',
      'themeMode': settings['themeMode'] is String &&
              const {'light', 'dark'}.contains(settings['themeMode'] as String)
          ? settings['themeMode'] as String
          : 'light',
      'homeGreeting': settings['homeGreeting'] is String
          ? settings['homeGreeting'] as String
          : 'Hôm nay yêu nàng nhé',
      'dailyMessages': settings['dailyMessages'] is List
          ? settings['dailyMessages'] as List
          : defaultDailyMessages,
      'alarmSound': settings['alarmSound'] is String
          ? settings['alarmSound'] as String
          : 'alarm_gentle',
      'alarmVolume': settings['alarmVolume'] is num
          ? (settings['alarmVolume'] as num).toInt()
          : 70,
      'autoUpdateCheck': settings['autoUpdateCheck'] is bool
          ? settings['autoUpdateCheck'] as bool
          : true,
      'personalPeriodSymptoms': settings['personalPeriodSymptoms'] is String
          ? settings['personalPeriodSymptoms'] as String
          : '',
      'personalPeriodCare': settings['personalPeriodCare'] is String
          ? settings['personalPeriodCare'] as String
          : '',
      'updateLastCheck': settings['updateLastCheck'] is String
          ? settings['updateLastCheck'] as String
          : null
    };
    if ((privateSettings['cycleLength'] as int) <= 0) {
      throw const FormatException('Độ dài chu kỳ không hợp lệ.');
    }
    final seasonMonths = settings['seasonMonths'] is List
        ? (settings['seasonMonths'] as List)
            .whereType<num>()
            .map((month) => month.toInt())
            .toList()
        : null;
    final notificationSettings = settings['notificationSettings'] is Map
        ? Map<String, dynamic>.from(settings['notificationSettings'] as Map)
        : <String, dynamic>{};

    // Bản sao lưu cũ chưa có danh sách kế hoạch đi chơi.
    if (trips.isEmpty && outings.isNotEmpty) {
      const legacyId = 'legacy-outing-plan';
      trips = [const OutingTrip(id: legacyId, name: 'Chuyến đi đã lưu')];
      for (var index = 0; index < outings.length; index++) {
        final stop = outings[index];
        outings[index] = OutingStop(
          id: stop.id,
          tripId: stop.tripId.isEmpty ? legacyId : stop.tripId,
          timeRange: stop.timeRange,
          place: stop.place,
          note: stop.note,
          address: stop.address,
          link: stop.link,
          imagePath: stop.imagePath,
          cost: stop.cost,
          sequence: stop.sequence,
        );
      }
    }

    // 2. Ghi dữ liệu mới; lỗi giữa chừng thì trả lại toàn bộ trạng thái cũ.
    final oldNotes = _notes;
    final oldOutings = _outings;
    final created = <String>[];
    Future<String> stageImage(List<int> bytes) async {
      final path = await saveImageBytes(bytes);
      created.add(path);
      return path;
    }

    Future<void> cleanup(Iterable<String> paths) async {
      for (final path in paths) {
        try {
          await deleteImage(path);
        } catch (_) {
          debugPrint('Không dọn được ảnh cũ.');
        }
      }
    }

    try {
      final restoredNotes = <NoteEntry>[];
      for (final note in notes) {
        final bytes = noteImages[note.id];
        restoredNotes.add(bytes == null
            ? note
            : NoteEntry(
                id: note.id,
                title: note.title,
                category: note.category,
                note: note.note,
                locationAddress: note.locationAddress,
                locationUrl: note.locationUrl,
                favorite: note.favorite,
                imagePath: await stageImage(bytes),
                updatedAt: note.updatedAt));
      }
      final restoredOutings = <OutingStop>[];
      for (final stop in outings) {
        final bytes = outingImages[stop.id];
        restoredOutings.add(bytes == null
            ? stop
            : OutingStop(
                id: stop.id,
                tripId: stop.tripId,
                timeRange: stop.timeRange,
                place: stop.place,
                note: stop.note,
                address: stop.address,
                link: stop.link,
                imagePath: await stageImage(bytes),
                cost: stop.cost,
                sequence: stop.sequence));
      }
      final changes = <String, Object?>{
        _notesKey: await _encrypt(jsonEncode(restoredNotes)),
        _plannerKey: await _encrypt(jsonEncode(planner)),
        _outingsKey: await _encrypt(jsonEncode(restoredOutings)),
        _outingTripsKey: await _encrypt(jsonEncode(trips)),
        _cyclesKey: await _encrypt(jsonEncode(cycles)),
        _alarmsKey: await _encrypt(jsonEncode(alarms)),
        _coupleQuestionsKey: await _encrypt(jsonEncode(questions)),
        if (seasonMonths != null)
          _seasonKey: seasonMonths.map((m) => m.toString()).toList(),
        for (final group in _notificationGroups)
          if (notificationSettings[group] is bool)
            'notifications.$group.v1': notificationSettings[group],
        _reminderKey: settings['remindersEnabled'] == true,
        _reminderTimeKey: settings['reminderHour'] is num
            ? (settings['reminderHour'] as num).toInt().clamp(0, 23)
            : 20,
        'reminders.minute.v1': settings['reminderMinute'] is num
            ? (settings['reminderMinute'] as num).toInt().clamp(0, 59)
            : 0,
      };
      final privateValue = await _encrypt(jsonEncode(privateSettings));
      final old = <String, dynamic>{
        for (final key in changes.keys) key: _prefs.get(key),
        _privateKey: await _secureStorage.read(key: _privateKey),
      };
      try {
        await _put(_restoreKey, await _encrypt(jsonEncode(old)));
      } catch (_) {
        await _prefs.reload();
        rethrow;
      }
      try {
        for (final item in changes.entries) {
          await _put(item.key, item.value);
        }
        await _secureStorage.write(key: _privateKey, value: privateValue);
        await _put(_restoreKey, null);
      } catch (_) {
        try {
          await _rollback(old);
        } catch (_) {
          await _prefs.reload();
          throw StateError('Cần mở lại ứng dụng để hoàn tác khôi phục.');
        }
        rethrow;
      }
      _notes = restoredNotes;
      _planner = planner;
      _outings = restoredOutings;
      _outingTrips = trips;
      _cycles = cycles;
      _alarms = alarms;
      _private = privateSettings;
      _coupleQuestions = questions;
      _decodeFailures.clear();
    } catch (_) {
      await cleanup(created);
      rethrow;
    }
    notifyListeners();
    await cleanup([
      ...oldNotes.map((e) => e.imagePath),
      ...oldOutings.map((e) => e.imagePath)
    ].whereType<String>());
  }

  Future<void> clearAll() async {
    await _coupleQuestionWrites;
    final wallpaper = wallpaperPath;
    if (wallpaper != null) await deleteImage(wallpaper);
    for (final note in _notes) {
      if (note.imagePath != null) await deleteImage(note.imagePath!);
    }
    for (final stop in _outings) {
      if (stop.imagePath != null) await deleteImage(stop.imagePath!);
    }
    _notes = [];
    _coupleQuestions = [];
    _planner = [];
    _outings = [];
    _outingTrips = [];
    _cycles = [];
    _alarms = [];
    _private = {};
    _decodeFailures.clear();
    await _prefs.clear();
    await _secureStorage.delete(key: _privateKey);
    // Xóa cả khóa mã hóa, rồi tạo khóa mới ngay để phiên hiện tại vẫn ghi được.
    await _secureStorage.delete(key: _secureKeyName);
    final generated = await _cipher.newSecretKey();
    final keyText = base64Encode(await generated.extractBytes());
    await _secureStorage.write(key: _secureKeyName, value: keyText);
    _dataKey = SecretKey(base64Decode(keyText));
    notifyListeners();
  }
}
