import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_converters.dart';

/// Firestore model for the `user_answers` collection.
class UserAnswerModel {
  const UserAnswerModel({
    required this.answerId,
    required this.questionId,
    required this.answerText,
    required this.answeredAt,
  });

  final String answerId;
  final String questionId;
  final String answerText;
  final DateTime answeredAt;

  factory UserAnswerModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return UserAnswerModel.fromMap(data, documentId: doc.id);
  }

  factory UserAnswerModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    return UserAnswerModel(
      answerId: (map['answer_id'] as String?) ?? documentId ?? '',
      questionId: (map['question_id'] as String?) ?? '',
      answerText: (map['answer_text'] as String?) ?? '',
      answeredAt: parseTimestamp(
        map['answered_at'],
        fallback: DateTime.fromMillisecondsSinceEpoch(0),
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'answer_id': answerId,
      'question_id': questionId,
      'answer_text': answerText,
      'answered_at': Timestamp.fromDate(answeredAt),
    };
  }

  UserAnswerModel copyWith({
    String? answerId,
    String? questionId,
    String? answerText,
    DateTime? answeredAt,
  }) {
    return UserAnswerModel(
      answerId: answerId ?? this.answerId,
      questionId: questionId ?? this.questionId,
      answerText: answerText ?? this.answerText,
      answeredAt: answeredAt ?? this.answeredAt,
    );
  }
}
