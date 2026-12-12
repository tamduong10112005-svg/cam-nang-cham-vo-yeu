import 'package:material_ui/material_ui.dart';

import '../../core/couple_question.dart';
import '../../core/local_store.dart';
import '../../shared/widgets.dart';

class CoupleQuestionsPage extends StatelessWidget {
  const CoupleQuestionsPage({super.key, required this.store});

  final LocalStore store;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Hỏi nhau')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _editQuestion(context, store),
          icon: const Icon(Icons.add),
          label: const Text('Thêm câu hỏi'),
        ),
        body: AnimatedBuilder(
          animation: store,
          builder: (context, _) {
            final questions = store.coupleQuestions;
            if (questions.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Thêm câu hỏi đầu tiên để cả hai cùng trả lời.'),
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              itemCount: questions.length,
              separatorBuilder: (_, __) => const SizedBox(height: 6),
              itemBuilder: (context, index) {
                final question = questions[index];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.chat_bubble_outline),
                    title: Text(
                      question.prompt,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                        '${question.author.label} hỏi · ${question.status}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => _QuestionPage(store, question.id),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      );
}

Future<void> _editQuestion(BuildContext context, LocalStore store,
        {CoupleQuestion? question, QuestionPartner? respondent}) =>
    Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => _QuestionEditor(
        store: store,
        question: question,
        respondent: respondent,
      ),
    ));

class _QuestionPage extends StatelessWidget {
  const _QuestionPage(this.store, this.id);

  final LocalStore store;
  final String id;

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa câu hỏi?'),
        content: const Text('Câu hỏi và cả hai câu trả lời sẽ bị xóa.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await store.deleteCoupleQuestion(id);
      if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context);
      }
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chưa xóa được câu hỏi. Hãy thử lại.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          final question =
              store.coupleQuestions.where((item) => item.id == id).firstOrNull;
          return Scaffold(
            appBar: AppBar(
              title: const Text('Câu hỏi'),
              actions: [
                if (question != null) ...[
                  IconButton(
                    tooltip: 'Sửa câu hỏi',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () =>
                        _editQuestion(context, store, question: question),
                  ),
                  IconButton(
                    tooltip: 'Xóa câu hỏi',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _delete(context),
                  ),
                ],
              ],
            ),
            body: question == null
                ? const Center(child: Text('Câu hỏi đã được xóa.'))
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      SoftCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SectionLabel('${question.author.label} hỏi'),
                            const SizedBox(height: 8),
                            SelectableText(
                              question.prompt,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 12),
                            Text(question.status),
                          ],
                        ),
                      ),
                      for (final partner in [
                        question.author,
                        question.author.other,
                      ])
                        _answerCard(context, question, partner),
                    ],
                  ),
          );
        },
      );

  Widget _answerCard(
      BuildContext context, CoupleQuestion question, QuestionPartner partner) {
    final answer = question.answerFor(partner);
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionLabel('${partner.label} trả lời'),
          const SizedBox(height: 8),
          if (answer.trim().isEmpty)
            const Text('Chưa có câu trả lời')
          else
            SelectableText(answer),
          TextButton.icon(
            onPressed: () => _editQuestion(context, store,
                question: question, respondent: partner),
            icon: const Icon(Icons.edit_outlined),
            label: Text(answer.trim().isEmpty ? 'Viết trả lời' : 'Sửa trả lời'),
          ),
        ],
      ),
    );
  }
}

class _QuestionEditor extends StatefulWidget {
  const _QuestionEditor({
    required this.store,
    this.question,
    this.respondent,
  });

  final LocalStore store;
  final CoupleQuestion? question;
  final QuestionPartner? respondent;

  @override
  State<_QuestionEditor> createState() => _QuestionEditorState();
}

class _QuestionEditorState extends State<_QuestionEditor> {
  final _form = GlobalKey<FormState>();
  late QuestionPartner _author = widget.question?.author ?? QuestionPartner.anh;
  late final _text = TextEditingController(
    text: widget.respondent == null
        ? widget.question?.prompt
        : widget.question?.answerFor(widget.respondent!),
  );
  bool _saving = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final existing = widget.question;
      final respondent = widget.respondent;
      final updated = switch ((existing, respondent)) {
        (final question?, final partner?) =>
          question.withAnswer(partner, _text.text),
        (final question?, null) => question.withQuestion(_author, _text.text),
        _ => CoupleQuestion(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            author: _author,
            prompt: _text.text,
          ),
      };
      await widget.store.saveCoupleQuestion(updated);
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chưa lưu được. Hãy thử lại.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final respondent = widget.respondent;
    final title = respondent != null
        ? '${respondent.label} trả lời'
        : widget.question == null
            ? 'Thêm câu hỏi'
            : 'Sửa câu hỏi';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (respondent == null) ...[
              const SectionLabel('Ai đặt câu hỏi?'),
              const SizedBox(height: 8),
              SegmentedButton<QuestionPartner>(
                segments: [
                  for (final partner in QuestionPartner.values)
                    ButtonSegment(value: partner, label: Text(partner.label)),
                ],
                selected: {_author},
                onSelectionChanged: _saving
                    ? null
                    : (selection) => setState(() => _author = selection.single),
              ),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: _text,
              readOnly: _saving,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              textCapitalization: TextCapitalization.sentences,
              minLines: 4,
              maxLines: 10,
              decoration: InputDecoration(
                labelText: respondent == null ? 'Câu hỏi' : 'Câu trả lời',
                alignLabelWithHint: true,
              ),
              validator: (value) =>
                  respondent == null && (value ?? '').trim().isEmpty
                      ? 'Hãy nhập câu hỏi.'
                      : null,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Đang lưu…' : 'Lưu'),
            ),
          ],
        ),
      ),
    );
  }
}
