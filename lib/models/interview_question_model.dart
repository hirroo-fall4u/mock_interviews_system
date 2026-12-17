import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore model for the `interview_questions` collection.
class InterviewQuestionModel {
  const InterviewQuestionModel({
    required this.questionId,
    required this.sessionId,
    required this.questionText,
    required this.questionNumber,
  });

  final String questionId;
  final String sessionId;
  final String questionText;
  final int questionNumber;

  factory InterviewQuestionModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return InterviewQuestionModel.fromMap(data, documentId: doc.id);
  }

  factory InterviewQuestionModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    return InterviewQuestionModel(
      questionId: (map['question_id'] as String?) ?? documentId ?? '',
      sessionId: (map['session_id'] as String?) ?? '',
      questionText: (map['question_text'] as String?) ?? '',
      questionNumber: (map['question_number'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'question_id': questionId,
      'session_id': sessionId,
      'question_text': questionText,
      'question_number': questionNumber,
    };
  }

  InterviewQuestionModel copyWith({
    String? questionId,
    String? sessionId,
    String? questionText,
    int? questionNumber,
  }) {
    return InterviewQuestionModel(
      questionId: questionId ?? this.questionId,
      sessionId: sessionId ?? this.sessionId,
      questionText: questionText ?? this.questionText,
      questionNumber: questionNumber ?? this.questionNumber,
    );
  }
}
