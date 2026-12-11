import 'package:material_ui/material_ui.dart';
import '../../core/local_store.dart';
import '../../core/notification_service.dart';
import '../../shared/widgets.dart';
import 'period_guide_page.dart';
import 'personal_period_page.dart';

class CyclePage extends StatelessWidget {
  const CyclePage({super.key, required this.store});
  final LocalStore store;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final start = store.cycleStart;
        final next = store.nextCycleDate;
        final days = store.daysUntilNextCycle;
        final fertile = store.fertileWindow;
        final cycleStatusText = next == null
            ? 'Chưa có dữ liệu chu kỳ'
            : (days == 0
                ? 'Dự kiến hôm nay · tham khảo'
                : (days == 1
                    ? 'Ngày mai · dự đoán tham khảo'
                    : 'Khoảng $days ngày nữa'));
        return ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            children: [
              const PageHeading(
                  eyebrow: 'Chăm sóc riêng tư',
                  title: 'Theo dõi chu kỳ',
                  subtitle: 'Ghi nhận nhẹ nhàng, dự đoán chỉ để tham khảo.'),
              FilledButton.tonalIcon(
                  onPressed: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const PeriodGuidePage())),
                  icon: const Icon(Icons.menu_book_outlined),
                  label: const Text('Cẩm nang phổ biến')),
              OutlinedButton.icon(
                  onPressed: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                          builder: (_) => PersonalPeriodPage(store: store))),
                  icon: const Icon(Icons.edit_note_outlined),
                  label: const Text('Kỳ kinh cá nhân')),
              const SizedBox(height: 12),
              SoftCard(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Row(children: [
                      const Icon(Icons.lock_outline, color: Color(0xFFB85F7D)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('Thông tin lưu trên thiết bị',
                            style: TextStyle(
                                color: Colors.brown.shade500, fontSize: 13)),
                      ),
                    ]),
                    const SizedBox(height: 18),
                    Text(cycleStatusText,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 20)),
                    if (next != null) ...[
                      const SizedBox(height: 5),
                      Text('Ngày dự kiến ${_date(next)}',
                          style: const TextStyle(
                              fontSize: 16,
                              color: Color(0xFFB85F7D),
                              fontWeight: FontWeight.w700))
                    ],
                    if (fertile != null) ...[
                      const SizedBox(height: 8),
                      Text(
                          'Cửa sổ tham khảo dễ thụ thai: ${_date(fertile.start)} – ${_date(fertile.end)}',
                          style: TextStyle(
                              fontSize: 13, color: Colors.brown.shade500)),
                    ],
                    if (days != null && days <= 3) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF1F5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.favorite,
                                color: Color(0xFFB85F7D), size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                days == 0
                                    ? 'Hôm nay dự kiến đến kỳ. Hãy chuẩn bị sẵn trà gừng ấm, nước ấm, túi chườm và luôn dịu dàng chia sẻ việc nhà với nàng.'
                                    : 'Sắp tới kỳ chu kỳ của nàng (còn $days ngày). Hãy quan tâm nàng hơn, chuẩn bị sẵn đồ ngọt nàng thích và nhắc nàng nghỉ ngơi sớm.',
                                style: TextStyle(
                                    height: 1.4,
                                    color: Colors.brown.shade700,
                                    fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Wrap(spacing: 8, children: [
                      OutlinedButton.icon(
                          onPressed: () => _editCycle(context),
                          icon: const Icon(Icons.edit_calendar_outlined),
                          label: Text(start == null
                              ? 'Nhập kỳ gần nhất'
                              : 'Cập nhật thông tin')),
                      OutlinedButton.icon(
                          onPressed: () => _editLog(context),
                          icon: const Icon(Icons.note_add_outlined),
                          label: const Text('Ghi triệu chứng')),
                    ]),
                  ])),
              const SizedBox(height: 14),
              SoftCard(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    const Text('Lưu ý quan trọng',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Text(
                        'Ngày hiển thị là ước tính dựa trên độ dài trung bình của các kỳ gần nhất. Cửa sổ dễ thụ thai chỉ để tham khảo, không dùng để tránh thai. Chu kỳ có thể thay đổi; ứng dụng không chẩn đoán bệnh.',
                        style: TextStyle(
                            height: 1.5, color: Colors.brown.shade500)),
                  ])),
              if (start != null) ...[
                const SizedBox(height: 18),
                const SectionLabel('Thông tin hiện tại'),
                const SizedBox(height: 10),
                SoftCard(
                    child: Column(children: [
                  _InfoRow(label: 'Ngày bắt đầu gần nhất', value: _date(start)),
                  const Divider(height: 20),
                  _InfoRow(
                      label: 'Độ dài chu kỳ trung bình',
                      value: '${store.averageCycleLength} ngày'),
                  if (store.cycles.length >= 2) ...[
                    const Divider(height: 20),
                    _InfoRow(
                        label: 'Số kỳ đã ghi',
                        value: '${store.cycles.length} kỳ')
                  ]
                ])),
              ],
              const SizedBox(height: 20),
              const SectionLabel('Lịch sử chu kỳ & ghi chú'),
              const SizedBox(height: 10),
              if (store.cycles.isEmpty)
                const SoftCard(
                    child: Padding(
                        padding: EdgeInsets.all(14),
                        child: Text(
                            'Các lần ghi chu kỳ và triệu chứng sẽ xuất hiện tại đây.'))),
              ...store.cycles.map((log) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SoftCard(
                      child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                        backgroundColor: Color(0xFFF5DCE5),
                        child: Icon(Icons.water_drop_outlined,
                            color: Color(0xFFB85F7D))),
                    title: Text('Bắt đầu ${_date(log.start)}',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                        [
                          if (log.end != null) 'Kết thúc ${_date(log.end!)}',
                          if (log.symptoms.isNotEmpty) log.symptoms,
                          if (log.mood.isNotEmpty) 'Tâm trạng: ${log.mood}',
                          if (log.pain > 0) 'Đau ${log.pain}/5'
                        ].join(' · '),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis),
                    trailing: IconButton(
                        tooltip: 'Xóa ghi chú',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _deleteLog(context, log)),
                    onTap: () => _editLog(context, log),
                  )))),
            ]);
      });

  Future<void> _editCycle(BuildContext context) async {
    DateTime selected = store.cycleStart ?? DateTime.now();
    final length = TextEditingController(text: '${store.cycleLength}');
    final result = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (context) => StatefulBuilder(
            builder: (context, setSheet) => Padding(
                  padding: EdgeInsets.fromLTRB(
                      22, 4, 22, MediaQuery.of(context).viewInsets.bottom + 24),
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Thông tin chu kỳ',
                            style: TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 21)),
                        const SizedBox(height: 8),
                        Text('Chỉ lưu trên thiết bị này.',
                            style: TextStyle(color: Colors.brown.shade400)),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                  context: context,
                                  initialDate: selected,
                                  firstDate: DateTime(2010),
                                  lastDate: DateTime.now());
                              if (picked != null) {
                                setSheet(() => selected = picked);
                              }
                            },
                            icon: const Icon(Icons.calendar_today_outlined),
                            label: Text('Ngày bắt đầu: ${_date(selected)}')),
                        const SizedBox(height: 12),
                        TextField(
                            controller: length,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Độ dài chu kỳ trung bình',
                                suffixText: 'ngày',
                                helperText: 'Nhập từ 21 đến 45 ngày')),
                        const SizedBox(height: 18),
                        SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('Lưu thông tin'))),
                        if (store.cycleStart != null)
                          Center(
                              child: TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Xóa ngày chu kỳ đã lưu'))),
                      ]),
                )));
    if (result == true) {
      await store.saveCycle(
          selected, (int.tryParse(length.text) ?? 28).clamp(21, 45).toInt());
      await NotificationService.instance.reschedule(store);
    }
    if (result == false && store.cycleStart != null) {
      await store.saveCycle(null, store.cycleLength);
      await NotificationService.instance.reschedule(store);
    }
    length.dispose();
  }

  Future<void> _editLog(BuildContext context, [CycleLog? old]) =>
      openCycleEditor(context, store, old: old);

  Future<void> _deleteLog(BuildContext context, CycleLog log) async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
                title: const Text('Xóa ghi chú chu kỳ?'),
                content: const Text('Không thể hoàn tác thao tác này.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Hủy')),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Xóa'))
                ]));
    if (yes == true) await store.deleteCycle(log.id);
  }

  static String _date(DateTime d) => '${d.day}/${d.month}/${d.year}';
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
            child: Text(label, style: TextStyle(color: Colors.brown.shade400))),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700))
      ]);
}

Future<void> openCycleEditor(BuildContext context, LocalStore store,
    {CycleLog? old, DateTime? initialDate}) async {
  DateTime start =
      old?.start ?? initialDate ?? store.cycleStart ?? DateTime.now();
  DateTime? end = old?.end;
  var symptoms = old?.symptoms ?? '';
  var mood = old?.mood ?? '';
  var pain = old?.pain ?? 0;
  final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
          builder: (context, setSheet) => Padding(
                padding: EdgeInsets.fromLTRB(
                    22, 4, 22, MediaQuery.of(context).viewInsets.bottom + 24),
                child: SingleChildScrollView(
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(
                          old == null
                              ? 'Ghi nhận chu kỳ'
                              : 'Sửa ghi chú chu kỳ',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 21)),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                          onPressed: () async {
                            final d = await showDatePicker(
                                context: context,
                                initialDate: start,
                                firstDate: DateTime(2010),
                                lastDate: DateTime.now());
                            if (d != null && context.mounted) {
                              setSheet(() {
                                start = d;
                                if (end?.isBefore(start) ?? false) end = null;
                              });
                            }
                          },
                          icon: const Icon(Icons.play_arrow),
                          label:
                              Text('Ngày bắt đầu: ${_cycleEditorDate(start)}')),
                      OutlinedButton.icon(
                          onPressed: () async {
                            final d = await showDatePicker(
                                context: context,
                                initialDate: end ?? start,
                                firstDate: start,
                                lastDate: DateTime.now());
                            if (d != null && context.mounted) {
                              setSheet(() => end = d);
                            }
                          },
                          icon: const Icon(Icons.stop),
                          label: Text(end == null
                              ? 'Thêm ngày kết thúc (nếu biết)'
                              : 'Ngày kết thúc: ${_cycleEditorDate(end!)}')),
                      TextFormField(
                          initialValue: symptoms,
                          onChanged: (value) => symptoms = value,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                              labelText:
                                  'Triệu chứng / vật dụng cần chuẩn bị')),
                      const SizedBox(height: 10),
                      TextFormField(
                          initialValue: mood,
                          onChanged: (value) => mood = value,
                          decoration:
                              const InputDecoration(labelText: 'Tâm trạng')),
                      const SizedBox(height: 8),
                      Text('Mức đau bụng: $pain/5'),
                      Slider(
                          value: pain.toDouble(),
                          min: 0,
                          max: 5,
                          divisions: 5,
                          label: '$pain',
                          onChanged: (v) => setSheet(() => pain = v.round())),
                      const SizedBox(height: 8),
                      SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('Lưu ghi chú'))),
                    ])),
              )));
  if (saved == true) {
    final log = CycleLog(
        id: old?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        start: start,
        end: end,
        symptoms: symptoms.trim(),
        mood: mood.trim(),
        pain: pain);
    await store.saveCycleLog(log);
    final latest = store.cycles.first.start;
    if (latest != store.cycleStart) {
      await store.saveCycle(latest, store.cycleLength);
    }
    await NotificationService.instance.reschedule(store);
  }
}

String _cycleEditorDate(DateTime date) =>
    "${date.day}/${date.month}/${date.year}";
