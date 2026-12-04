import 'package:material_ui/material_ui.dart';

import '../../core/local_store.dart';
import '../../shared/widgets.dart';

/// Trang gợi ý chăm sóc theo mùa, mở từ ô "Gợi ý chăm sóc theo mùa" ở Trang chủ.
class SeasonTipsPage extends StatelessWidget {
  const SeasonTipsPage({super.key, required this.store});
  final LocalStore store;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          final month = DateTime.now().month;
          final rainy = store.seasonMonths.contains(month);
          final tips = rainy
              ? const [
                  'Mang áo mưa hoặc ô khi ra ngoài',
                  'Kiểm tra giày và túi chống nước',
                  'Chọn món nóng như canh, súp',
                  'Dọn đồ khô, phơi lại gối nếu ẩm',
                ]
              : const [
                  'Uống đủ nước, mang mũ và kính',
                  'Dùng kem chống nắng cho nàng',
                  'Gợi ý đồ uống giải nhiệt',
                  'Sắp xếp buổi đi chơi vào sáng sớm',
                ];
          final months = store.seasonMonths.toSet();
          return Scaffold(
            appBar: AppBar(title: const Text('Gợi ý theo mùa')),
            body: ListView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                children: [
                  const PageHeading(
                      eyebrow: 'Chu đáo mỗi ngày',
                      title: 'Gợi ý chăm sóc theo mùa',
                      subtitle:
                          'Những việc nhỏ để nàng thoải mái hơn trong tháng này.'),
                  SoftCard(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Row(children: [
                          CircleAvatar(
                              backgroundColor: rainy
                                  ? const Color(0xFFE9F1FA)
                                  : const Color(0xFFFFF1D5),
                              child: Icon(
                                  rainy
                                      ? Icons.umbrella_outlined
                                      : Icons.wb_sunny_outlined,
                                  color: const Color(0xFFB85F7D))),
                          const SizedBox(width: 10),
                          Expanded(
                              child: Text(rainy ? 'Mùa mưa' : 'Mùa nắng',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16))),
                        ]),
                        const SizedBox(height: 8),
                        ...tips.map((tip) => Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Row(children: [
                              const Icon(Icons.check_circle_outline,
                                  size: 17, color: Color(0xFFB85F7D)),
                              const SizedBox(width: 8),
                              Expanded(child: Text(tip))
                            ]))),
                      ])),
                  const SizedBox(height: 20),
                  const SectionLabel('Tháng mùa mưa'),
                  const SizedBox(height: 8),
                  SoftCard(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Wrap(
                            spacing: 4,
                            children: List.generate(12, (index) {
                              final value = index + 1;
                              return FilterChip(
                                  label: Text('T$value'),
                                  selected: months.contains(value),
                                  onSelected: (selected) {
                                    final updated = [...months];
                                    if (selected) {
                                      updated.add(value);
                                    } else {
                                      updated.remove(value);
                                    }
                                    updated.sort();
                                    store.saveSeasonMonths(updated);
                                  });
                            })),
                        const SizedBox(height: 10),
                        Text(
                            'Ứng dụng dùng danh sách này để nhắc bạn chuẩn bị phù hợp khi thời tiết chuyển mùa. Mặc định là tháng 5–10.',
                            style: TextStyle(
                                fontSize: 12,
                                height: 1.45,
                                color: Colors.brown.shade400)),
                      ])),
                ]),
          );
        },
      );
}
