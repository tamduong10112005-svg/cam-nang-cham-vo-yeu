import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../shared/widgets.dart';

typedef _Source = ({String label, String url});

const _pain = (
  label: 'NHS · Đau bụng kinh',
  url: 'https://www.nhs.uk/symptoms/period-pain/'
);
const _pms = (
  label: 'Office on Women’s Health · PMS',
  url: 'https://womenshealth.gov/menstrual-cycle/premenstrual-syndrome'
);
const _problems = (
  label: 'Office on Women’s Health · Vấn đề kinh nguyệt',
  url: 'https://womenshealth.gov/menstrual-cycle/period-problems'
);
const _heavy = (
  label: 'NHS · Kinh ra nhiều',
  url: 'https://www.nhs.uk/conditions/heavy-periods/'
);
const _pelvic = (
  label: 'NHS · Đau vùng chậu',
  url: 'https://www.nhs.uk/symptoms/pelvic-pain/'
);
const _ectopic = (
  label: 'NHS · Triệu chứng thai ngoài tử cung',
  url: 'https://www.nhs.uk/conditions/ectopic-pregnancy/symptoms/'
);
const _tss = (
  label: 'NHS · Hội chứng sốc nhiễm độc',
  url: 'https://www.nhs.uk/conditions/toxic-shock-syndrome/'
);
const _migraine = (
  label: 'NHS · Đau nửa đầu',
  url: 'https://www.nhs.uk/conditions/migraine/'
);

const _topics =
    <({String title, String symptoms, String care, List<_Source> sources})>[
  (
    title: 'Đau bụng dưới, lưng hoặc đùi',
    symptoms:
        'Có thể đau quặn, đau âm ỉ hoặc nhói ngay trước hay lúc bắt đầu kỳ kinh. Cơn đau có thể lan xuống đùi hoặc ra lưng.',
    care:
        'Thử chườm ấm qua một lớp vải, tắm ấm, xoa nhẹ bụng/lưng hoặc đi bộ nhẹ. Nếu cần thuốc giảm đau, hỏi dược sĩ về paracetamol hoặc ibuprofen phù hợp và đọc nhãn. Hỏi trước khi dùng ibuprofen nếu có thể mang thai, từng loét dạ dày, có bệnh thận, dùng thuốc chống đông hoặc từng phản ứng với thuốc chống viêm.',
    sources: [
      _pain,
      (
        label: 'NHS · Ibuprofen cho người lớn',
        url: 'https://www.nhs.uk/medicines/ibuprofen-for-adults/'
      )
    ],
  ),
  (
    title: 'Đầy hơi, buồn nôn, tiêu chảy hoặc táo bón',
    symptoms:
        'Có thể bị chướng bụng, thay đổi đại tiện hoặc buồn nôn quanh kỳ kinh. Ghi lại thời điểm và mức độ để nhận ra triệu chứng có lặp theo chu kỳ hay không.',
    care:
        'Uống nước và thử chia nhỏ bữa ăn nếu thấy dễ chịu hơn. Đi khám nếu triệu chứng mới, kéo dài ngoài kỳ kinh hoặc làm gián đoạn sinh hoạt. Đau vùng chậu kèm sốt hoặc nôn cần được đánh giá sớm.',
    sources: [_pms, _problems, _pelvic],
  ),
  (
    title: 'Đau đầu hoặc đau nửa đầu',
    symptoms:
        'Đau đầu có thể xuất hiện trước hoặc trong kỳ kinh. Đau nửa đầu có thể kèm buồn nôn, nhạy ánh sáng và tiếng động.',
    care:
        'Nghỉ nơi yên và tối, uống đủ nước, ăn và ngủ đều. Ghi lại cơn đau và ngày kinh. Trao đổi với bác sĩ nếu cơn đau hay lặp lại hoặc khó kiểm soát. Đau đầu đột ngột dữ dội, yếu liệt hoặc khó nói cần cấp cứu.',
    sources: [_migraine],
  ),
  (
    title: 'Căng ngực, nổi mụn và thay đổi thèm ăn',
    symptoms:
        'Căng đau ngực, da dễ nổi mụn, thay đổi khẩu vị hoặc thèm một số món có thể thuộc nhóm triệu chứng tiền kinh nguyệt. Các triệu chứng có thể thay đổi giữa các tháng.',
    care:
        'Ăn đều, ngủ đủ, vận động phù hợp và ghi lại khi triệu chứng xuất hiện hoặc giảm. Nếu khó chịu kéo dài ngoài kỳ kinh hoặc ảnh hưởng sinh hoạt, hãy hỏi nhân viên y tế.',
    sources: [
      _pms,
      (
        label: 'NHS · Hội chứng tiền kinh nguyệt',
        url: 'https://www.nhs.uk/conditions/pre-menstrual-syndrome/'
      )
    ],
  ),
  (
    title: 'Mệt, khó ngủ, khó tập trung hoặc đổi tâm trạng',
    symptoms:
        'Có thể dễ cáu, buồn, lo, khó tập trung hoặc ngủ khác thường. PMS thường xuất hiện trước kỳ kinh và giảm sau khi kinh bắt đầu. Triệu chứng rất nặng và lặp lại có thể cần đánh giá PMDD.',
    care:
        'Thử ngủ và ăn đúng giờ, vận động nhẹ và giảm căng thẳng. Theo dõi ít nhất hai chu kỳ nếu có thể. Đi khám nếu triệu chứng ảnh hưởng học tập, công việc hay sinh hoạt. Nếu có ý định làm hại bản thân hoặc thấy mình không an toàn, tìm hỗ trợ khẩn cấp ngay.',
    sources: [
      _pms,
      (
        label: 'NHS · PMDD',
        url:
            'https://www.nhs.uk/conditions/pmdd-premenstrual-dysphoric-disorder/'
      )
    ],
  ),
  (
    title: 'Kinh ra nhiều, kéo dài hoặc có cục máu',
    symptoms:
        'Các dấu hiệu ra nhiều gồm phải thay băng hoặc tampon mỗi 1–2 giờ, tràn ra quần/ga, kéo dài hơn 7 ngày, hoặc có cục máu lớn khoảng trên 2,5 cm.',
    care:
        'Ghi số ngày, tần suất thay băng, cỡ cục máu và mức ảnh hưởng. Đặt lịch khám nếu thường xuyên ra nhiều, thấy mệt hoặc hay hụt hơi vì có thể cần kiểm tra thiếu máu. Ra máu nhiều kèm choáng, ngất hoặc khó thở cần cấp cứu.',
    sources: [_heavy, _pelvic],
  ),
  (
    title: 'Trễ kinh, chu kỳ thất thường hoặc ra máu giữa kỳ',
    symptoms:
        'Thời điểm có kinh có thể thay đổi vì nhiều nguyên nhân. Ra máu giữa kỳ hoặc sau quan hệ, hay đau khi quan hệ, đi tiểu hoặc đại tiện cần được hỏi bác sĩ.',
    care:
        'Ghi ngày và lượng máu. Nếu có khả năng mang thai, thử thai. Đi khám nếu mất kinh nhiều kỳ, chu kỳ thay đổi kéo dài, hoặc chảy máu bất thường. Nếu có thể mang thai và có đau bụng/vùng chậu hoặc ra máu bất thường, tìm trợ giúp y tế ngay.',
    sources: [
      _problems,
      _pain,
      _ectopic,
      (
        label: 'NHS · Trễ kinh hoặc mất kinh',
        url: 'https://www.nhs.uk/symptoms/missed-or-late-periods/'
      )
    ],
  ),
];

class PeriodGuidePage extends StatelessWidget {
  const PeriodGuidePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Cẩm nang kỳ kinh phổ biến')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            const Text(
                'Triệu chứng quanh kỳ kinh khác nhau ở mỗi người. Nội dung dùng để tham khảo và chuẩn bị khi đi khám.'),
            const SizedBox(height: 12),
            SoftCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('Khi nào cần trợ giúp ngay',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  const Text(
                      'Đi cấp cứu nếu đau vùng chậu đột ngột dữ dội hoặc tăng nhanh, ra máu rất nhiều kèm choáng, ngất hoặc khó thở. Nếu có thể mang thai và bị đau vùng chậu hoặc ra máu bất thường, cần được đánh giá sớm. Đau một bên kèm đau chóp vai, choáng hoặc ngất cần cấp cứu.'),
                  const SizedBox(height: 8),
                  const Text(
                      'Nếu sốt cao, phát ban, nôn hoặc đột ngột rất mệt khi đang dùng tampon/cốc nguyệt san, tháo sản phẩm và tìm trợ giúp y tế khẩn cấp.'),
                  _sourceButtons(context, [_pelvic, _ectopic, _tss]),
                ])),
            const SizedBox(height: 12),
            for (final topic in _topics)
              ExpansionTile(
                title: Text(topic.title),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(topic.symptoms),
                  const SizedBox(height: 8),
                  Text(topic.care),
                  _sourceButtons(context, topic.sources),
                ],
              ),
          ],
        ),
      );

  Widget _sourceButtons(BuildContext context, List<_Source> sources) => Wrap(
        spacing: 8,
        children: [
          for (final source in sources)
            TextButton(
              onPressed: () async {
                if (!await launchUrl(Uri.parse(source.url),
                        mode: LaunchMode.externalApplication) &&
                    context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Không mở được nguồn tham khảo.')));
                }
              },
              child: Text(source.label),
            ),
        ],
      );
}
