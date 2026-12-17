import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_converters.dart';

/// Firestore model for the `interview_history` collection.
class InterviewHistoryModel {
  const InterviewHistoryModel({
    required this.historyId,
    required this.sessionId,
    required this.overallFeedbackId,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.incorrectAnswers,
    required this.totalScore,
    required this.generatedAt,
  });

  final String historyId;
  final String sessionId;
  final String overallFeedbackId;
  final int totalQuestions;
  final int correctAnswers;
  final int incorrectAnswers;
  final double totalScore;
  final DateTime generatedAt;

  factory InterviewHistoryModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return InterviewHistoryModel.fromMap(data, documentId: doc.id);
  }

  factory InterviewHistoryModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    return InterviewHistoryModel(
      historyId: (map['history_id'] as String?) ?? documentId ?? '',
      sessionId: (map['session_id'] as String?) ?? '',
      overallFeedbackId: (map['overall_feedback_id'] as String?) ?? '',
      totalQuestions: (map['total_questions'] as num?)?.toInt() ?? 0,
      correctAnswers: (map['correct_answers'] as num?)?.toInt() ?? 0,
      incorrectAnswers: (map['incorrect_answers'] as num?)?.toInt() ?? 0,
      totalScore: (map['total_score'] as num?)?.toDouble() ?? 0,
      generatedAt: parseTimestamp(
        map['generated_at'],
        fallback: DateTime.fromMillisecondsSinceEpoch(0),
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'history_id': historyId,
      'session_id': sessionId,
      'overall_feedback_id': overallFeedbackId,
      'total_questions': totalQuestions,
      'correct_answers': correctAnswers,
      'incorrect_answers': incorrectAnswers,
      'total_score': totalScore,
      'generated_at': Timestamp.fromDate(generatedAt),
    };
  }

  InterviewHistoryModel copyWith({
    String? historyId,
    String? sessionId,
    String? overallFeedbackId,
    int? totalQuestions,
    int? correctAnswers,
    int? incorrectAnswers,
    double? totalScore,
    DateTime? generatedAt,
  }) {
    return InterviewHistoryModel(
      historyId: historyId ?? this.historyId,
      sessionId: sessionId ?? this.sessionId,
      overallFeedbackId: overallFeedbackId ?? this.overallFeedbackId,
      totalQuestions: totalQuestions ?? this.totalQuestions,
      correctAnswers: correctAnswers ?? this.correctAnswers,
      incorrectAnswers: incorrectAnswers ?? this.incorrectAnswers,
      totalScore: totalScore ?? this.totalScore,
      generatedAt: generatedAt ?? this.generatedAt,
    );
  }
}
