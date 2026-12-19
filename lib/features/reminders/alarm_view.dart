import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/alarm_service.dart';
import '../../core/advance.dart';
import 'lead_picker.dart';
import '../../core/local_store.dart';
import '../../core/notification_service.dart';

const _rose = Color(0xFFB85F7D);
const _weekdayLabels = [
  'Thứ 2',
  'Thứ 3',
  'Thứ 4',
  'Thứ 5',
  'Thứ 6',
  'Thứ 7',
  'Chủ nhật'
];

String _two(int value) => value.toString().padLeft(2, '0');
String _alarmDateLabel(DateTime date) =>
    '${_two(date.day)}/${_two(date.month)}/${date.year}';

String alarmTimeText(AlarmEntry alarm) =>
    '${_two(alarm.hour)}:${_two(alarm.minute)}';

String weekdayLabel(int weekday) => _weekdayLabels[(weekday - 1).clamp(0, 6)];

/// Mô tả kiểu lặp bằng tiếng Việt, ví dụ "Hằng ngày", "Thứ 2, Thứ 6".
String alarmRepeatText(AlarmEntry alarm) {
  switch (alarm.mode) {
    case 'once':
      final date = DateTime.tryParse(alarm.oneShotDate ?? '');
      return date == null ? 'Một lần' : 'Một lần · ${_alarmDateLabel(date)}';
    case 'weekdays':
      final days = alarm.weekdays.where((day) => day >= 1 && day <= 7).toList()
        ..sort();
      if (days.isEmpty || days.length == 7) return 'Hằng ngày';
      return days.map(weekdayLabel).join(', ');
    case 'monthly':
      return 'Ngày ${alarm.monthDay ?? 1} hằng tháng';
    case 'yearly':
      return '${_two(alarm.dayOfMonth ?? 1)}/${_two(alarm.month ?? 1)} hằng năm';
    default:
      return 'Hằng ngày';
  }
}

/// Dòng "Tiếp theo: …" hiển thị dưới mỗi thẻ báo thức.
String alarmNextText(DateTime? next) {
  if (next == null) return 'Chưa có lần reo tiếp theo';
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(next.year, next.month, next.day);
  final difference = day.difference(today).inDays;
  final time = '${_two(next.hour)}:${_two(next.minute)}';
  if (difference <= 0) return 'Tiếp theo: Hôm nay $time';
  if (difference == 1) return 'Tiếp theo: Ngày mai $time';
  if (difference < 7) {
    return 'Tiếp theo: ${weekdayLabel(next.weekday)}, '
        '${_two(next.day)}/${_two(next.month)} $time';
  }
  return 'Tiếp theo: ${weekdayLabel(next.weekday)}, '
      '${_two(next.day)}/${_two(next.month)} $time';
}

/// Mở form thêm/sửa báo thức dạng bottom sheet.
///
/// Trả về `true` nếu đồng hồ cho phép báo chính xác, `false` nếu chỉ dùng được
/// chế độ gần đúng, `null` khi người dùng hủy.
Future<bool?> openAlarmEditor(BuildContext context, LocalStore store,
    {AlarmEntry? alarm, DateTime? initialDate}) async {
  final exact = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) =>
        AlarmEditorSheet(store: store, alarm: alarm, initialDate: initialDate),
  );
  if (exact == false && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text(
            'Android chưa cho phép báo thức chính xác. Báo thức có thể reo trễ vài phút.')));
  }
  return exact;
}

void _showAlarmPermissionHint(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
    content:
        Text('Hãy cho phép thông báo trong cài đặt Android để báo thức reo.'),
  ));
}

class AlarmListSection extends StatelessWidget {
  const AlarmListSection({super.key, required this.store});
  final LocalStore store;

  @override
  Widget build(BuildContext context) {
    final alarms = [...store.alarms]..sort(
        (a, b) => (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (alarms.isEmpty)
        _EmptyAlarms(onAdd: () => openAlarmEditor(context, store)),
      for (final alarm in alarms) AlarmCard(store: store, alarm: alarm),
      if (kIsWeb)
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Text(
            'Trên iPhone/PWA, báo thức chỉ reo khi ứng dụng đang mở. Đóng tab thì không có thông báo nền.',
            style:
                TextStyle(fontSize: 12, height: 1.45, color: Color(0xFF826E77)),
          ),
        ),
    ]);
  }
}

class _EmptyAlarms extends StatelessWidget {
  const _EmptyAlarms({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 28, bottom: 20),
        child: Center(
            child: Column(children: [
          const Icon(Icons.alarm_add_outlined,
              size: 44, color: Color(0xFFD9A5B6)),
          const SizedBox(height: 10),
          const Text('Chưa có báo thức nào',
              style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text('Đặt giờ để nhắc nhẹ nhàng những việc quan tâm.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Color(0xFF826E77))),
          const SizedBox(height: 12),
          OutlinedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Thêm báo thức')),
        ])),
      );
}

class AlarmCard extends StatelessWidget {
  const AlarmCard({super.key, required this.store, required this.alarm});
  final LocalStore store;
  final AlarmEntry alarm;

  Future<void> _toggle(BuildContext context, bool enabled) async {
    await store.setAlarmEnabled(alarm.id, enabled);
    var notificationsAllowed = true;
    if (enabled) {
      notificationsAllowed =
          await NotificationService.instance.requestPermission();
      await AlarmService.instance.ensureExactPermission();
    }
    final exact = await AlarmService.instance.rescheduleAlarms(store);
    if (!notificationsAllowed && context.mounted) {
      _showAlarmPermissionHint(context);
    } else if (enabled && !exact && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Android chưa cho phép báo thức chính xác. Báo thức có thể reo trễ vài phút.')));
    }
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
              title: const Text('Xóa báo thức?'),
              content:
                  Text('Báo thức ${alarmTimeText(alarm)} sẽ không reo nữa.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: const Text('Giữ lại')),
                FilledButton(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    child: const Text('Xóa'))
              ],
            ));
    if (confirmed != true) return;
    await store.deleteAlarm(alarm.id);
    await AlarmService.instance.rescheduleAlarms(store);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Map<String, int>>(
        valueListenable: Advance.skipped,
        builder: (context, _, child) => _card(context));
  }

  Widget _card(BuildContext context) {
    final first = nextOccurrence(alarm, DateTime.now());
    final next = Advance.nextAlarm(alarm, DateTime.now());
    final label = alarm.label.trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        color:
            alarm.enabled ? const Color(0xFFFFF8FA) : const Color(0xFFF0ECEE),
        surfaceTintColor: Colors.transparent,
        child: Padding(
            padding: const EdgeInsets.all(18),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(alarmTimeText(alarm),
                          style: const TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w800,
                              height: 1.05,
                              color: Colors.black)),
                      if (label.isNotEmpty)
                        Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(label,
                                style: const TextStyle(
                                    color: Colors.black,
                                    fontWeight: FontWeight.w700))),
                      Text(
                          alarm.enabled
                              ? alarmRepeatText(alarm)
                              : 'Đã tắt · ${alarmRepeatText(alarm)}',
                          style: const TextStyle(
                              fontSize: 12, color: Colors.black)),
                      if (alarm.enabled)
                        Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(alarmNextText(next),
                                style: const TextStyle(
                                    fontSize: 12, color: Colors.black))),
                    ])),
                Switch(
                    value: alarm.enabled,
                    onChanged: (v) => _toggle(context, v)),
              ]),
              if (alarm.enabled && first != null)
                if (Advance.omitted('a:${alarm.id}', first))
                  Text('Đã bỏ qua ${dueText(first)}',
                      style: const TextStyle(color: Colors.black))
                else
                  TextButton.icon(
                      style:
                          TextButton.styleFrom(foregroundColor: Colors.black),
                      icon: const Icon(Icons.alarm_off_outlined),
                      label: const Text('Bỏ qua lần tới'),
                      onPressed: () async {
                        if (!first.isAfter(DateTime.now())) return;
                        await Advance.skip('a:${alarm.id}', first);
                        if (kIsWeb) {
                          await AlarmService.instance.rescheduleAlarms(store);
                        }
                      }),
              Row(children: [
                const Icon(Icons.volume_up_outlined,
                    size: 16, color: Colors.black),
                const SizedBox(width: 4),
                Text(
                    AlarmService.usesAndroidAlarmVolume
                        ? 'Âm lượng máy'
                        : '${alarm.volume}%',
                    style: const TextStyle(fontSize: 12, color: Colors.black)),
                if (alarm.vibrate) ...[
                  const SizedBox(width: 12),
                  const Icon(Icons.vibration, size: 16, color: Colors.black),
                ],
                const Spacer(),
                IconButton(
                    tooltip: 'Sửa',
                    icon: const Icon(Icons.edit_outlined, color: Colors.black),
                    onPressed: () =>
                        openAlarmEditor(context, store, alarm: alarm)),
                IconButton(
                    tooltip: 'Xóa',
                    icon: const Icon(Icons.delete_outline, color: Colors.black),
                    onPressed: () => _delete(context)),
              ]),
            ])),
      ),
    );
  }
}

class AlarmEditorSheet extends StatefulWidget {
  const AlarmEditorSheet(
      {super.key, required this.store, this.alarm, this.initialDate});
  final LocalStore store;
  final AlarmEntry? alarm;
  final DateTime? initialDate;
  @override
  State<AlarmEditorSheet> createState() => _AlarmEditorSheetState();
}

class _AlarmEditorSheetState extends State<AlarmEditorSheet>
    with WidgetsBindingObserver {
  late final TextEditingController _label;
  late TimeOfDay _time;
  late String _mode;
  DateTime? _oneShotDate;
  late Set<int> _weekdays;
  late int _monthDay;
  late int _month;
  late int _dayOfMonth;
  late bool _vibrate;
  late String _soundKey;
  late int _volume, _ringSeconds, _delayMinutes, _leadMinutes;
  String? _error;
  bool _saving = false;
  bool _testing = false;
  bool _importing = false;
  bool _changingVolume = false;
  bool _readingVolume = false;
  bool _foreground = true;
  bool? _fullScreen;
  Timer? _volumeRefresh;
  List<AlarmSound> _customSounds = [];
  String? _playingKey;

  @override
  void initState() {
    super.initState();
    final alarm = widget.alarm;
    _label = TextEditingController(text: alarm?.label ?? '');
    _time = TimeOfDay(hour: alarm?.hour ?? 7, minute: alarm?.minute ?? 0);
    _mode = alarm?.mode ?? 'once';
    _weekdays = {...?alarm?.weekdays};
    _monthDay = alarm?.monthDay ?? 1;
    final now = DateTime.now();
    final defaultTime =
        DateTime(now.year, now.month, now.day, _time.hour, _time.minute);
    _oneShotDate = DateTime.tryParse(alarm?.oneShotDate ?? '') ??
        widget.initialDate ??
        DateTime(
            now.year, now.month, now.day + (defaultTime.isAfter(now) ? 0 : 1));
    _month = alarm?.month ?? now.month;
    _dayOfMonth = alarm?.dayOfMonth ?? now.day;
    _leadMinutes = alarm?.leadMinutes ?? 60;
    _ringSeconds = alarm?.ringSeconds ?? 60;
    _delayMinutes = alarm?.delayMinutes ?? 10;
    _vibrate = alarm?.vibrate ?? true;
    _soundKey = alarm?.soundKey ?? widget.store.alarmSound;
    _volume = alarm?.volume ?? widget.store.alarmVolume;
    AlarmService.instance.onPreviewChanged = _handlePreviewChanged;
    if (AlarmService.usesAndroidAlarmVolume) {
      WidgetsBinding.instance.addObserver(this);
      unawaited(AlarmService.instance.useAlarmVolumeButtons(true));
      unawaited(_refreshVolume());
      unawaited(_initializeCustomSounds());
      unawaited(_checkFullScreen());
      _volumeRefresh = Timer.periodic(const Duration(milliseconds: 600),
          (_) => unawaited(_refreshVolume()));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _volumeRefresh?.cancel();
    unawaited(AlarmService.instance.useAlarmVolumeButtons(false));
    _label.dispose();
    if (AlarmService.instance.onPreviewChanged == _handlePreviewChanged) {
      AlarmService.instance.onPreviewChanged = null;
    }
    unawaited(AlarmService.instance.stopPreview());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) {
      unawaited(_refreshVolume());
      unawaited(_checkFullScreen());
    }
  }

  Future<void> _checkFullScreen() async {
    final allowed = await AlarmService.instance.canUseFullScreen();
    if (mounted) setState(() => _fullScreen = allowed);
  }

  Future<void> _refreshVolume() async {
    if (!_foreground || _changingVolume || _readingVolume) return;
    _readingVolume = true;
    try {
      final volume = await AlarmService.instance.readSystemVolume();
      if (mounted && !_changingVolume && volume != null && volume != _volume) {
        setState(() => _volume = volume);
      }
    } finally {
      _readingVolume = false;
    }
  }

  Future<void> _setVolume(double value) async {
    try {
      final actual =
          await AlarmService.instance.applySystemVolume(value.round());
      if (mounted && actual != null) setState(() => _volume = actual);
    } finally {
      _changingVolume = false;
    }
  }

  Future<void> _loadCustomSounds({String? selected}) async {
    final sounds = await AlarmService.instance.customSounds();
    if (!mounted) return;
    setState(() {
      _customSounds = sounds;
      if (selected != null) _soundKey = selected;
      if (![...alarmSounds, ...sounds].any((item) => item.key == _soundKey)) {
        _soundKey = alarmSounds.first.key;
      }
    });
  }

  Future<void> _initializeCustomSounds() async {
    try {
      await _loadCustomSounds();
    } on MissingPluginException {
      // Kênh Android chưa sẵn sàng.
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Chưa đọc được danh sách chuông cá nhân.');
      }
    }
  }

  Future<void> _pickSoundFile() async {
    setState(() {
      _importing = true;
      _error = null;
    });
    try {
      await AlarmService.instance.stopPreview();
      // Recorders can label the same extension with different MIME types.
      // Validate the selected file during import instead of filtering it here.
      final picked = await FilePicker.pickFiles(type: FileType.any);
      if (!mounted || picked.isEmpty) return;
      final file = picked.single;
      final path = file.path;
      if (path == null) throw const FormatException('Không đọc được tệp.');
      final key = await AlarmService.instance.importSound(path, file.name);
      if (key == null) throw const FormatException('Không đọc được tệp.');
      await _loadCustomSounds(selected: key);
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'Không thêm được chuông. Chọn tệp nhạc hoặc ghi âm hợp lệ, tối đa 20 MB.');
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  void _handlePreviewChanged() {
    if (!mounted) return;
    setState(() => _playingKey = AlarmService.instance.previewKey);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
        context: context,
        initialTime: _time,
        builder: (pickerContext, child) => MediaQuery(
            data: MediaQuery.of(pickerContext)
                .copyWith(alwaysUse24HourFormat: true),
            child: child!));
    if (picked != null && mounted) setState(() => _time = picked);
  }

  Future<void> _pickOneShotDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final last = DateTime(today.year + 5, 12, 31);
    final savedDate = _oneShotDate;
    final initial = savedDate == null ||
            savedDate.isBefore(today) ||
            savedDate.isAfter(last)
        ? today
        : savedDate;
    final picked = await showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: today,
        lastDate: last,
        helpText: 'Chọn ngày báo thức',
        cancelText: 'Hủy',
        confirmText: 'Chọn');
    if (picked != null && mounted) setState(() => _oneShotDate = picked);
  }

  Future<void> _testAndroidAlert() async {
    setState(() => _testing = true);
    String message;
    try {
      message =
          await AlarmService.instance.testAndroidAlert(_soundKey, _vibrate);
    } catch (_) {
      message =
          'Không gửi được thông báo thử. Hãy kiểm tra cài đặt thông báo Android.';
    }
    if (!mounted) return;
    setState(() => _testing = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _togglePreview(String soundKey) async {
    if (_playingKey == soundKey) {
      await AlarmService.instance.stopPreview();
      return;
    }
    await AlarmService.instance.playPreview(soundKey, _volume);
  }

  Future<void> _save() async {
    var mode = _mode;
    if (mode == 'weekdays' && _weekdays.isEmpty) mode = 'daily';
    if (mode == 'once' && _oneShotDate == null) {
      setState(() => _error = 'Hãy chọn ngày cho báo thức một lần.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    await AlarmService.instance.stopPreview();
    final alarm = AlarmEntry(
      id: widget.alarm?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      label: _label.text.trim(),
      hour: _time.hour,
      minute: _time.minute,
      enabled: widget.alarm?.enabled ?? true,
      vibrate: _vibrate,
      leadMinutes: _leadMinutes,
      ringSeconds: _ringSeconds,
      delayMinutes: _delayMinutes,
      soundKey: _soundKey,
      volume: _volume,
      mode: mode,
      oneShotDate: mode == 'once' ? _oneShotDate?.toIso8601String() : null,
      weekdays: mode == 'weekdays' ? (_weekdays.toList()..sort()) : const [],
      monthDay: mode == 'monthly' ? _monthDay : null,
      month: mode == 'yearly' ? _month : null,
      dayOfMonth: mode == 'yearly' ? _dayOfMonth : null,
    );
    try {
      if (mode == 'once' && nextOccurrence(alarm, DateTime.now()) == null) {
        setState(
            () => _error = 'Giờ đã qua. Hãy chọn ngày và giờ trong tương lai.');
        return;
      }
      var notificationsAllowed = true;
      if (alarm.enabled) {
        notificationsAllowed =
            await NotificationService.instance.requestPermission();
        await AlarmService.instance.ensureExactPermission();
        if (mode == 'once' && nextOccurrence(alarm, DateTime.now()) == null) {
          if (mounted) {
            setState(() => _error = 'Giờ đã qua. Hãy chọn một giờ khác.');
          }
          return;
        }
      }
      await widget.store.saveAlarm(alarm);
      await widget.store
          .saveAlarmDefaults(soundKey: _soundKey, volume: _volume);
      final exact = await AlarmService.instance.rescheduleAlarms(widget.store);
      if (mounted) {
        if (!notificationsAllowed) _showAlarmPermissionHint(context);
        Navigator.pop(context, exact);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'Chưa lập được lịch báo thức. Hãy kiểm tra quyền Android và thử lại.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
            22, 6, 22, MediaQuery.of(context).viewInsets.bottom + 24),
        child: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.alarm == null ? 'Thêm báo thức' : 'Sửa báo thức',
                    style: const TextStyle(
                        fontSize: 21, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                if (_mode == 'once') ...[
                  SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                          onPressed: _pickOneShotDate,
                          icon: const Icon(Icons.calendar_month),
                          label: Text(_oneShotDate == null
                              ? 'Chọn ngày báo thức'
                              : 'Ngày báo thức: ${_alarmDateLabel(_oneShotDate!)}'))),
                  const SizedBox(height: 8),
                ],
                Row(children: [
                  Expanded(
                      child: OutlinedButton.icon(
                          onPressed: _pickTime,
                          icon: const Icon(Icons.schedule),
                          label: Text(
                              '${_two(_time.hour)}:${_two(_time.minute)}',
                              style: const TextStyle(
                                  fontSize: 22, fontWeight: FontWeight.w800)))),
                ]),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                    initialValue: _mode,
                    decoration: const InputDecoration(labelText: 'Kiểu lặp'),
                    items: const [
                      DropdownMenuItem(value: 'once', child: Text('Không lặp')),
                      DropdownMenuItem(
                          value: 'daily', child: Text('Hằng ngày')),
                      DropdownMenuItem(
                          value: 'weekdays', child: Text('Trong tuần')),
                      DropdownMenuItem(
                          value: 'monthly', child: Text('Hằng tháng')),
                      DropdownMenuItem(
                          value: 'yearly', child: Text('Hằng năm')),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _mode = value);
                    }),
                if (_mode == 'weekdays')
                  Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Chọn thứ trong tuần',
                                style: TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w600)),
                            Wrap(spacing: 6, children: [
                              for (var weekday = 1; weekday <= 7; weekday++)
                                FilterChip(
                                    label: Text(weekdayLabel(weekday)),
                                    selected: _weekdays.contains(weekday),
                                    onSelected: (selected) => setState(() =>
                                        selected
                                            ? _weekdays.add(weekday)
                                            : _weekdays.remove(weekday))),
                            ]),
                            if (_weekdays.isEmpty)
                              const Text(
                                  'Không chọn thứ nào thì báo thức reo hằng ngày.',
                                  style: TextStyle(
                                      fontSize: 12, color: Color(0xFF826E77))),
                          ])),
                if (_mode == 'monthly')
                  Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: DropdownButtonFormField<int>(
                          initialValue: _monthDay,
                          decoration: const InputDecoration(
                              labelText: 'Ngày trong tháng'),
                          items: [
                            for (var day = 1; day <= 31; day++)
                              DropdownMenuItem(
                                  value: day, child: Text('Ngày $day'))
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _monthDay = value);
                            }
                          })),
                if (_mode == 'yearly')
                  Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(children: [
                        Expanded(
                            child: DropdownButtonFormField<int>(
                                initialValue: _dayOfMonth,
                                decoration:
                                    const InputDecoration(labelText: 'Ngày'),
                                items: [
                                  for (var day = 1; day <= 31; day++)
                                    DropdownMenuItem(
                                        value: day, child: Text('$day'))
                                ],
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() => _dayOfMonth = value);
                                  }
                                })),
                        const SizedBox(width: 10),
                        Expanded(
                            child: DropdownButtonFormField<int>(
                                initialValue: _month,
                                decoration:
                                    const InputDecoration(labelText: 'Tháng'),
                                items: [
                                  for (var month = 1; month <= 12; month++)
                                    DropdownMenuItem(
                                        value: month,
                                        child: Text('Tháng $month'))
                                ],
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() => _month = value);
                                  }
                                })),
                      ])),
                const SizedBox(height: 10),
                TextField(
                    controller: _label,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                        labelText: 'Nhãn',
                        hintText: 'Ví dụ: Dậy pha cà phê cho nàng')),
                const SizedBox(height: 12),
                LeadPicker(
                    minutes: _leadMinutes,
                    onChanged: (v) => setState(() => _leadMinutes = v)),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                    initialValue: _ringSeconds,
                    decoration:
                        const InputDecoration(labelText: 'Thời gian reo'),
                    items: [
                      for (final seconds in alarmDurations)
                        DropdownMenuItem(
                            value: seconds,
                            child: Text(switch (seconds) {
                              0 => 'Đến khi tắt',
                              30 => '30 giây',
                              _ => '${seconds ~/ 60} phút'
                            }))
                    ],
                    onChanged: (value) =>
                        setState(() => _ringSeconds = value!)),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                    initialValue: _delayMinutes,
                    decoration: const InputDecoration(labelText: 'Reo lại sau'),
                    items: [
                      for (final minutes in alarmDelays)
                        DropdownMenuItem(
                            value: minutes, child: Text('$minutes phút'))
                    ],
                    onChanged: (value) =>
                        setState(() => _delayMinutes = value!)),
                if (AlarmService.usesAndroidAlarmVolume)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.fullscreen),
                    title: const Text('Toàn màn hình khi khóa máy'),
                    subtitle: Text(_fullScreen == true
                        ? 'Đã cho phép · Vuốt lên để tắt khi chuông reo'
                        : 'Cho phép để báo thức hiện khi màn hình tắt.'),
                    trailing: _fullScreen == true
                        ? const Icon(Icons.check_circle)
                        : TextButton(
                            onPressed: () async {
                              await AlarmService.instance.allowFullScreen();
                              await _checkFullScreen();
                            },
                            child: const Text('Cho phép')),
                  ),
                SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Rung khi reo'),
                    value: _vibrate,
                    onChanged: (value) => setState(() => _vibrate = value)),
                const SizedBox(height: 4),
                const Text('Âm thanh báo thức',
                    style:
                        TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
                  TextButton.icon(
                      onPressed: _testing || _saving ? null : _testAndroidAlert,
                      icon: const Icon(Icons.notifications_active_outlined),
                      label: const Text('Thử thông báo và chuông (7 giây)')),
                if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
                  TextButton.icon(
                      onPressed:
                          AlarmService.instance.openAndroidNotificationSettings,
                      icon: const Icon(Icons.settings_outlined),
                      label: const Text('Cài đặt thông báo Android')),
                if (AlarmService.usesAndroidAlarmVolume)
                  TextButton.icon(
                    onPressed: _importing || _saving ? null : _pickSoundFile,
                    icon: const Icon(Icons.audio_file_outlined),
                    label: Text(_importing
                        ? 'Đang thêm tệp…'
                        : 'Thêm nhạc / tệp ghi âm'),
                  ),
                for (final sound in [...alarmSounds, ..._customSounds])
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: IconButton(
                        tooltip: _playingKey == sound.key
                            ? 'Dừng nghe thử'
                            : 'Nghe thử',
                        icon: Icon(
                            _playingKey == sound.key
                                ? Icons.stop_circle_outlined
                                : Icons.play_circle_outline,
                            color: _rose),
                        onPressed: () => _togglePreview(sound.key)),
                    title: Text(sound.label),
                    trailing: _soundKey == sound.key
                        ? const Icon(Icons.check_circle, color: _rose)
                        : null,
                    onTap: () {
                      setState(() => _soundKey = sound.key);
                      unawaited(_togglePreview(sound.key));
                    },
                  ),
                if (AlarmService.usesAndroidAlarmVolume)
                  const Text('Âm lượng báo thức của điện thoại'),
                Row(children: [
                  const Icon(Icons.volume_down),
                  Expanded(
                      child: Slider(
                          value: _volume.toDouble(),
                          min: 0,
                          max: 100,
                          divisions: 20,
                          label: '$_volume%',
                          onChangeStart: (_) => _changingVolume = true,
                          onChanged: (value) =>
                              setState(() => _volume = value.round()),
                          onChangeEnd: _setVolume)),
                  Text('$_volume%', style: const TextStyle(fontSize: 12)),
                  IconButton(
                      tooltip: 'Nghe thử 7 giây ở mức này',
                      icon: const Icon(Icons.play_circle_outline),
                      onPressed: () => AlarmService.instance
                          .playPreview(_soundKey, _volume)),
                ]),
                if (_error != null)
                  Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(_error!,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                              fontSize: 12))),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(
                      child: OutlinedButton(
                          onPressed:
                              _saving ? null : () => Navigator.pop(context),
                          child: const Text('Hủy'))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: FilledButton(
                          onPressed: _saving || _importing ? null : _save,
                          child: const Text('Lưu'))),
                ]),
              ]),
        ),
      );
}
