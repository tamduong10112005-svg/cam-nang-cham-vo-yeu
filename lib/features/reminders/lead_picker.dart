import 'package:material_ui/material_ui.dart';

class LeadPicker extends StatelessWidget {
  const LeadPicker({super.key, required this.minutes, required this.onChanged});
  final int minutes;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => DropdownButtonFormField<int>(
      initialValue: minutes,
      decoration: const InputDecoration(
          labelText: 'Thông báo trước giờ',
          helperText: 'Nhắc nhẹ, không phát chuông báo thức'),
      items: [
        for (final m in {
          0,
          5,
          10,
          15,
          30,
          45,
          60,
          120,
          180,
          360,
          720,
          1440,
          minutes
        })
          DropdownMenuItem(
              value: m,
              child: Text(m == 0
                  ? 'Không nhắc trước'
                  : m == 1440
                      ? '1 ngày'
                      : m % 60 == 0
                          ? '${m ~/ 60} giờ'
                          : '$m phút'))
      ],
      onChanged: (v) {
        if (v != null) onChanged(v);
      });
}
