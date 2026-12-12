import 'package:flutter/foundation.dart';

enum QuestionPartner {
  anh('Anh'),
  em('Em');

  const QuestionPartner(this.label);

  final String label;

  QuestionPartner get other => this == anh ? em : anh;
}

@immutable
class CoupleQuestion {
  const CoupleQuestion({
    required this.id,
    required this.author,
    required this.prompt,
    this.hisAnswer = '',
    this.herAnswer = '',
  });

  final String id;
  final QuestionPartner author;
  final String prompt;
  final String hisAnswer;
  final String herAnswer;

  String answerFor(QuestionPartner partner) =>
      partner == QuestionPartner.anh ? hisAnswer : herAnswer;

  String get status {
    final waitingForAnh = hisAnswer.trim().isEmpty;
    final waitingForEm = herAnswer.trim().isEmpty;
    if (waitingForAnh && waitingForEm) return 'Chờ anh và em trả lời';
    if (waitingForAnh) return 'Chờ anh trả lời';
    if (waitingForEm) return 'Chờ em trả lời';
    return 'Cả hai đã trả lời';
  }

  CoupleQuestion withQuestion(QuestionPartner author, String prompt) =>
      CoupleQuestion(
        id: id,
        author: author,
        prompt: prompt,
        hisAnswer: hisAnswer,
        herAnswer: herAnswer,
      );

  CoupleQuestion withAnswer(QuestionPartner partner, String answer) =>
      CoupleQuestion(
        id: id,
        author: author,
        prompt: prompt,
        hisAnswer: partner == QuestionPartner.anh ? answer : hisAnswer,
        herAnswer: partner == QuestionPartner.em ? answer : herAnswer,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'author': author.name,
        'prompt': prompt,
        'hisAnswer': hisAnswer,
        'herAnswer': herAnswer,
      };

  factory CoupleQuestion.fromJson(Map<String, dynamic> json) => CoupleQuestion(
        id: json['id'] as String,
        author: QuestionPartner.values.byName(json['author'] as String),
        prompt: json['prompt'] as String,
        hisAnswer: json['hisAnswer'] as String? ?? '',
        herAnswer: json['herAnswer'] as String? ?? '',
      );
}
