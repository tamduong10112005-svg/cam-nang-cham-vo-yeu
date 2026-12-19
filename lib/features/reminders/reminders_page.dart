import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/local_store.dart';
import '../../core/advance.dart';
import 'lead_picker.dart';
import '../../core/notification_service.dart';
import '../../shared/widgets.dart';

class RemindersPage extends StatefulWidget {
  const RemindersPage(
      {super.key, required this.store, this.initialKind = 'Kỷ niệm'});
  final LocalStore store;
  final String initialKind;
  @override
  State<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends State<RemindersPage> {
  late String _kind = widget.initialKind;
  String _query = '';
  bool _hideDone = false;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: widget.store,
        builder: (context, _) {
          final query = _query.trim().toLowerCase();
          final entries = widget.store.planner
              .where((e) =>
                  e.kind == _kind &&
                  (!_hideDone || !e.done) &&
                  (query.isEmpty ||
                      '${e.title} ${e.details}'.toLowerCase().contains(query)))
              .toList()
            ..sort((a, b) =>
                (a.date ?? DateTime(2200)).compareTo(b.date ?? DateTime(2200)));
          final rainy =
              widget.store.seasonMonths.contains(DateTime.now().month);
          return Scaffold(
            backgroundColor: Colors.transparent,
            floatingActionButton: FloatingActionButton.extended(
                onPressed: () => _edit(),
                icon: const Icon(Icons.add),
                label: const Text('Thêm lịch')),
            body:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Wrap(spacing: 8, runSpacing: 4, children: [
                    for (final filter in const {
                      'Kỷ niệm': 'Kỷ niệm',
                      'Việc chăm sóc': 'Việc cần làm',
                      'Sức khỏe': 'Sức khỏe',
                      'Lịch hẹn': 'Lịch hẹn',
                    }.entries)
                      ChoiceChip(
                        label: Text(filter.value),
                        selected: _kind == filter.key,
                        onSelected: (_) => setState(() => _kind = filter.key),
                      ),
                  ])),
              const SizedBox(height: 12),
              Expanded(
                  child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                      children: [
                    _searchRow(),
                    if (_kind == 'Kỷ niệm') _seasonPanel(rainy),
                    if (entries.isEmpty) _emptyState(),
                    if (kIsWeb) _webReminderNotice(),
                    ...entries.map(_entryCard),
                    if (_kind == 'Kỷ niệm')
                      const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Text(
                              'Chọn ngày nhắc sớm, khoảng nhắc trước giờ và nội dung màn hình khóa khi chỉnh sửa lịch.',
                              style: TextStyle(
                                  fontSize: 12,
                                  height: 1.45,
                                  color: Color(0xFF826E77)))),
                  ])),
            ]),
          );
        },
      );

  Widget _searchRow() => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextField(
              controller: _search,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                  isDense: true,
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'Tìm theo tiêu đề hoặc ghi chú',
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          }))),
          Row(children: [
            FilterChip(
                label: const Text('Ẩn việc đã xong'),
                selected: _hideDone,
                onSelected: (value) => setState(() => _hideDone = value)),
            if (_kind == 'Việc chăm sóc' && entriesDone > 0)
              Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text('$entriesDone việc đã xong',
                      style: TextStyle(
                          fontSize: 12, color: Colors.brown.shade400))),
          ]),
        ]),
      );

  int get entriesDone =>
      widget.store.planner.where((e) => e.kind == _kind && e.done).length;

  Widget _webReminderNotice() => const Padding(
        padding: EdgeInsets.fromLTRB(20, 10, 20, 0),
        child: Text(
          'Trên iPhone, hãy thêm ứng dụng vào Màn hình chính và cho phép thông báo. Nhắc hẹn chạy khi ứng dụng đang mở; để báo đúng giờ khi đã đóng ứng dụng cần máy chủ gửi thông báo.',
          style:
              TextStyle(fontSize: 12, height: 1.45, color: Color(0xFF826E77)),
        ),
      );

  Widget _emptyState() => Padding(
        padding: const EdgeInsets.only(top: 28, bottom: 20),
        child: Center(
            child: Column(children: [
          Icon(_kind == 'Kỷ niệm' ? Icons.event : Icons.favorite_border,
              size: 44, color: const Color(0xFFD9A5B6)),
          const SizedBox(height: 10),
          Text('Chưa có ${_kind.toLowerCase()}',
              style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          OutlinedButton.icon(
              onPressed: () => _edit(),
              icon: const Icon(Icons.add),
              label: const Text('Thêm mới')),
        ])),
      );

  Widget _entryCard(PlannerEntry entry) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Dismissible(
          key: ValueKey(entry.id),
          direction: DismissDirection.endToStart,
          background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 20),
              decoration: BoxDecoration(
                  color: Colors.red.shade100,
                  borderRadius: BorderRadius.circular(20)),
              child: const Icon(Icons.delete_outline)),
          onDismissed: (_) async {
            await widget.store.deletePlanner(entry.id);
            await NotificationService.instance.reschedule(widget.store);
          },
          child: SoftCard(
              child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: _kind == 'Việc chăm sóc'
                ? Checkbox(
                    value: entry.done,
                    onChanged: (v) async {
                      await widget.store.savePlanner(entry.copyWith(done: v));
                      await NotificationService.instance
                          .reschedule(widget.store);
                    })
                : CircleAvatar(
                    backgroundColor: const Color(0xFFFFF1F5),
                    child: Icon(
                        _kind == 'Sức khỏe'
                            ? Icons.health_and_safety_outlined
                            : Icons.event,
                        color: const Color(0xFFB85F7D))),
            title: Text(entry.title,
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    decoration:
                        entry.done ? TextDecoration.lineThrough : null)),
            subtitle: Text(
                [
                  if (entry.date != null) _date(entry.date!),
                  if (entry.repeat == 'monthly') 'Lặp hằng tháng',
                  if (entry.repeat == 'yearly') 'Lặp hằng năm',
                  if (entry.repeat == 'daily') 'Lặp hằng ngày',
                  if (entry.repeat == 'weekly') 'Lặp hằng tuần',
                  if (entry.details.isNotEmpty) entry.details,
                  if (entry.notification)
                    entry.showContent
                        ? 'Có thông báo hiện nội dung'
                        : 'Có thông báo ẩn nội dung',
                  if (entry.notification)
                    'Lúc ${(entry.reminderHour ?? widget.store.reminderHour).toString().padLeft(2, '0')}:${(entry.reminderMinute ?? widget.store.reminderMinute).toString().padLeft(2, '0')}'
                ].join(' · '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
            trailing: IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _edit(entry)),
            onTap: () => _edit(entry),
          )),
        ),
      );

  Widget _seasonPanel(bool rainy) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SoftCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(
                backgroundColor:
                    rainy ? const Color(0xFFE9F1FA) : const Color(0xFFFFF1D5),
                child: Icon(
                    rainy ? Icons.umbrella_outlined : Icons.wb_sunny_outlined,
                    color: const Color(0xFFB85F7D))),
            const SizedBox(width: 10),
            Expanded(
                child: Text(rainy ? 'Mùa mưa' : 'Mùa nắng',
                    style: const TextStyle(fontWeight: FontWeight.w800))),
          ]),
          const SizedBox(height: 8),
          ...(rainy
                  ? [
                      'Mang áo mưa hoặc ô',
                      'Kiểm tra giày và túi chống nước',
                      'Chọn món nóng như canh, súp'
                    ]
                  : [
                      'Uống đủ nước, mang mũ và kính',
                      'Dùng kem chống nắng',
                      'Gợi ý đồ uống giải nhiệt'
                    ])
              .map((s) => Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(children: [
                    const Icon(Icons.check_circle_outline,
                        size: 17, color: Color(0xFFB85F7D)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(s))
                  ]))),
        ])),
      );

  Future<void> _edit([PlannerEntry? entry]) =>
      openPlannerEditor(context, widget.store, kind: _kind, entry: entry);

  static String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

Future<void> openPlannerEditor(BuildContext context, LocalStore store,
    {required String kind, PlannerEntry? entry, DateTime? initialDate}) async {
  var title = entry?.title ?? '';
  var details = entry?.details ?? '';
  DateTime? date = entry?.date ?? initialDate;
  var priority = entry?.priority ?? 1;
  var notification = entry?.notification ?? kind != 'Lịch hẹn';
  var showContent = entry?.showContent ?? kind != 'Lịch hẹn';
  var repeat = entry?.repeat ?? (kind == 'Kỷ niệm' ? 'yearly' : 'none');
  var done = entry?.done ?? false;
  var leadMinutes = entry?.leadMinutes ?? 30;
  var legacy = entry?.legacyAnniversary ?? false;
  DateTime? early = entry?.earlyAt;
  String? error;
  final group = switch (kind) {
    'Kỷ niệm' => 'anniversary',
    'Sức khỏe' => 'health',
    'Việc chăm sóc' => 'task',
    _ => null
  };
  var enableGroup = false;
  var reminderTime = TimeOfDay(
      hour: entry?.reminderHour ?? store.reminderHour,
      minute: entry?.reminderMinute ?? store.reminderMinute);
  DateTime? event() {
    final d = date;
    return d == null
        ? null
        : DateTime(
            d.year, d.month, d.day, reminderTime.hour, reminderTime.minute);
  }

  DateTime? next() {
    final start = event();
    return start == null ? null : nextReminder(start, DateTime.now(), repeat);
  }

  if (early != null && event() != null && next() != null) {
    early = next()!.subtract(event()!.difference(early));
  }
  final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
          builder: (context, setSheet) => Padding(
                padding: EdgeInsets.fromLTRB(
                    22, 6, 22, MediaQuery.of(context).viewInsets.bottom + 24),
                child: SingleChildScrollView(
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(entry == null ? 'Thêm $kind' : 'Chỉnh sửa lịch',
                          style: const TextStyle(
                              fontSize: 21, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 14),
                      TextFormField(
                          initialValue: title,
                          onChanged: (value) => title = value,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                              labelText: 'Tên sự kiện / công việc')),
                      const SizedBox(height: 10),
                      TextFormField(
                          initialValue: details,
                          onChanged: (value) => details = value,
                          maxLines: 3,
                          decoration: const InputDecoration(
                              labelText:
                                  'Ghi chú, kế hoạch hoặc thông tin cần chuẩn bị')),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                                context: context,
                                initialDate: date ?? DateTime.now(),
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100));
                            if (picked != null) setSheet(() => date = picked);
                          },
                          icon: const Icon(Icons.calendar_month),
                          label: Text(date == null
                              ? 'Chọn ngày'
                              : 'Ngày ${plannerDateText(date!)}')),
                      DropdownButtonFormField<String>(
                          initialValue: repeat,
                          decoration: const InputDecoration(
                              labelText: 'Lặp lại lịch nhắc'),
                          items: const [
                            DropdownMenuItem(
                                value: 'none', child: Text('Không lặp')),
                            DropdownMenuItem(
                                value: 'daily', child: Text('Hằng ngày')),
                            DropdownMenuItem(
                                value: 'weekly', child: Text('Hằng tuần')),
                            DropdownMenuItem(
                                value: 'monthly', child: Text('Hằng tháng')),
                            DropdownMenuItem(
                                value: 'yearly', child: Text('Hằng năm')),
                          ],
                          onChanged: (v) {
                            if (v != null) setSheet(() => repeat = v);
                          }),
                      if (kind == 'Việc chăm sóc')
                        DropdownButtonFormField<int>(
                            initialValue: priority,
                            decoration:
                                const InputDecoration(labelText: 'Ưu tiên'),
                            items: const [
                              DropdownMenuItem(value: 0, child: Text('Thấp')),
                              DropdownMenuItem(
                                  value: 1, child: Text('Bình thường')),
                              DropdownMenuItem(value: 2, child: Text('Cao'))
                            ],
                            onChanged: (v) {
                              if (v != null) setSheet(() => priority = v);
                            }),
                      SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Bật nhắc theo lịch'),
                          subtitle:
                              const Text('Lên thông báo đúng giờ đã chọn'),
                          value: notification,
                          onChanged: (v) => setSheet(() => notification = v)),
                      if (notification)
                        SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Hiện nội dung thông báo'),
                            subtitle: const Text(
                                'Tắt để màn hình khóa chỉ ghi "Có lịch nhắc riêng tư"'),
                            value: showContent,
                            onChanged: (v) => setSheet(() => showContent = v)),
                      if (notification || kind == 'Lịch hẹn')
                        ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.schedule),
                            title: Text(kind == 'Lịch hẹn'
                                ? 'Giờ hẹn'
                                : 'Giờ và phút nhắc'),
                            subtitle: Text(reminderTime.format(context)),
                            trailing: const Icon(Icons.edit_outlined),
                            onTap: () async {
                              final picked = await showTimePicker(
                                  context: context, initialTime: reminderTime);
                              if (picked != null) {
                                setSheet(() => reminderTime = picked);
                              }
                            }),
                      if (notification) ...[
                        if (group != null && !store.notificationEnabled(group))
                          SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text('Bật thông báo nhóm $kind'),
                              subtitle: const Text(
                                  'Nhóm đang tắt trong Hồ sơ. Bật để nhận nhắc cho các lịch đã chọn trong nhóm.'),
                              value: enableGroup,
                              onChanged: (v) =>
                                  setSheet(() => enableGroup = v)),
                        if (legacy && repeat == 'yearly')
                          SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text(
                                  'Giữ nhắc trước 30, 7, 3 và 1 ngày'),
                              value: legacy,
                              onChanged: (v) => setSheet(() => legacy = v)),
                        ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.event_available_outlined),
                            title: const Text('Nhắc sớm vào ngày giờ riêng'),
                            subtitle: Text(early == null
                                ? 'Chọn ngày và giờ (không bắt buộc)'
                                : dueText(early!)),
                            trailing: early == null
                                ? const Icon(Icons.add)
                                : IconButton(
                                    icon: const Icon(Icons.clear),
                                    tooltip: 'Bỏ nhắc sớm',
                                    onPressed: () => setSheet(() {
                                          early = null;
                                          error = null;
                                        })),
                            onTap: () async {
                              final due = next();
                              final now = DateTime.now();
                              if (due == null) {
                                setSheet(() => error =
                                    'Hãy chọn ngày và giờ sự kiện trong tương lai.');
                                return;
                              }
                              final suggested = early ??
                                  due.subtract(const Duration(days: 2));
                              final picked = await showDatePicker(
                                  context: context,
                                  initialDate: suggested.isBefore(now)
                                      ? now
                                      : suggested.isAfter(due)
                                          ? due
                                          : suggested,
                                  firstDate:
                                      DateTime(now.year, now.month, now.day),
                                  lastDate: due);
                              if (picked == null || !context.mounted) return;
                              final time = await showTimePicker(
                                  context: context,
                                  initialTime:
                                      TimeOfDay.fromDateTime(suggested));
                              if (time == null || !context.mounted) return;
                              final chosen = DateTime(picked.year, picked.month,
                                  picked.day, time.hour, time.minute);
                              setSheet(() {
                                if (!chosen.isAfter(DateTime.now()) ||
                                    !chosen.isBefore(due)) {
                                  error =
                                      'Giờ nhắc sớm phải sau hiện tại và trước giờ sự kiện.';
                                } else {
                                  early = chosen;
                                  error = null;
                                }
                              });
                            }),
                        LeadPicker(
                            minutes: leadMinutes,
                            onChanged: (v) => setSheet(() => leadMinutes = v)),
                        if (next() != null)
                          Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Text([
                                if (early != null)
                                  'Nhắc sớm · ${dueText(early!)}',
                                if (leadMinutes > 0 &&
                                    next()!
                                        .subtract(
                                            Duration(minutes: leadMinutes))
                                        .isAfter(DateTime.now()) &&
                                    early !=
                                        next()!.subtract(
                                            Duration(minutes: leadMinutes)))
                                  'Nhắc trước · ${dueText(next()!.subtract(Duration(minutes: leadMinutes)))}',
                                'Đến giờ · ${dueText(next()!)}',
                                if (repeat != 'none' && early != null)
                                  'Các lần sau giữ cùng khoảng nhắc sớm.',
                              ].join('\n'))),
                        if (error != null)
                          Text(error!,
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.error)),
                      ],
                      if (kind == 'Việc chăm sóc')
                        CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Đã hoàn thành'),
                            value: done,
                            onChanged: (v) =>
                                setSheet(() => done = v ?? false)),
                      const SizedBox(height: 12),
                      SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                              onPressed: () {
                                if (notification &&
                                    early != null &&
                                    (next() == null ||
                                        !early!.isBefore(next()!))) {
                                  setSheet(() => error =
                                      'Chọn lại mốc nhắc sớm trước giờ sự kiện.');
                                  return;
                                }
                                if (notification &&
                                    date == null &&
                                    kind != 'Việc chăm sóc') {
                                  setSheet(() =>
                                      error = 'Hãy chọn ngày để bật nhắc.');
                                  return;
                                }
                                Navigator.pop(context, true);
                              },
                              child: const Text('Lưu'))),
                    ])),
              )));
  if (saved == true && title.trim().isNotEmpty) {
    final item = PlannerEntry(
        id: entry?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        kind: kind,
        title: title.trim(),
        details: details.trim(),
        date: date,
        priority: priority,
        done: done,
        notification: notification,
        showContent: showContent,
        leadMinutes: leadMinutes,
        legacyAnniversary: legacy && repeat == 'yearly',
        earlyAt: early == null || next() == null
            ? null
            : event()!.subtract(next()!.difference(early!)),
        repeat: repeat,
        reminderHour: reminderTime.hour,
        reminderMinute: reminderTime.minute);
    if (notification && enableGroup && group != null) {
      await store.saveNotificationGroup(group, true);
    }
    await store.savePlanner(item);
    if (notification &&
        !await NotificationService.instance.requestPermission() &&
        context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Đã lưu lịch; hãy cấp quyền thông báo để nhận lời nhắc.')));
    }
    if (notification || entry?.notification == true) {
      await NotificationService.instance.reschedule(store);
    }
  }
}

String plannerDateText(DateTime d) => "${d.day}/${d.month}/${d.year}";
