import 'package:material_ui/material_ui.dart';

import '../../core/local_store.dart';

class PersonalPeriodPage extends StatefulWidget {
  const PersonalPeriodPage({super.key, required this.store});
  final LocalStore store;

  @override
  State<PersonalPeriodPage> createState() => _PersonalPeriodPageState();
}

class _PersonalPeriodPageState extends State<PersonalPeriodPage> {
  late String _symptoms = widget.store.personalPeriodSymptoms;
  late String _care = widget.store.personalPeriodCare;
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await widget.store.savePersonalPeriodNotes(_symptoms, _care);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Chưa lưu được ghi chú. Hãy thử lại.')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Kỳ kinh cá nhân')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
                'Ghi lại điều bạn thường gặp và cách chăm sóc phù hợp với mình. Ghi chú được lưu trên thiết bị và có trong bản sao lưu.'),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: _symptoms,
              onChanged: (value) => _symptoms = value,
              minLines: 3,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Triệu chứng cá nhân',
                hintText: 'Ví dụ: Đau lưng vào ngày đầu',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: _care,
              onChanged: (value) => _care = value,
              minLines: 3,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Cách chăm sóc cá nhân',
                hintText: 'Ví dụ: Chườm ấm và nghỉ thêm',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
                onPressed: _saving ? null : _save,
                child: const Text('Lưu ghi chú')),
          ],
        ),
      );
}
