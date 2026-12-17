import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_converters.dart';

/// Supported `feedback_type` values for the `ai_feedback` collection.
abstract final class FeedbackTypes {
  static const String individual = 'individual';
  static const String overall = 'overall';

  static const List<String> all = [individual, overall];
}

/// Firestore model for the `ai_feedback` collection.
class AiFeedbackModel {
  const AiFeedbackModel({
    required this.feedbackId,
    required this.sessionId,
    this.answerId,
    required this.feedbackType,
    required this.score,
    required this.strengths,
    required this.weaknesses,
    required this.suggestions,
    this.idealAnswer,
    this.overallSummary,
    required this.createdAt,
  })  : assert(
          feedbackType != FeedbackTypes.individual || idealAnswer != null,
          'idealAnswer must be provided when feedbackType is individual.',
        ),
        assert(
          feedbackType != FeedbackTypes.overall || overallSummary != null,
          'overallSummary must be provided when feedbackType is overall.',
        );

  final String feedbackId;
  final String sessionId;
  final String? answerId;
  final String feedbackType;
  final double score;
  final String strengths;
  final String weaknesses;
  final String suggestions;
  final String? idealAnswer;
  final String? overallSummary;
  final DateTime createdAt;

  factory AiFeedbackModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return AiFeedbackModel.fromMap(data, documentId: doc.id);
  }

  factory AiFeedbackModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    return AiFeedbackModel(
      feedbackId: (map['feedback_id'] as String?) ?? documentId ?? '',
      sessionId: (map['session_id'] as String?) ?? '',
      answerId: map['answer_id'] as String?,
      feedbackType: (map['feedback_type'] as String?) ?? FeedbackTypes.individual,
      score: (map['score'] as num?)?.toDouble() ?? 0,
      strengths: (map['strengths'] as String?) ?? '',
      weaknesses: (map['weaknesses'] as String?) ?? '',
      suggestions: (map['suggestions'] as String?) ?? '',
      idealAnswer: map['ideal_answer'] as String?,
      overallSummary: map['overall_summary'] as String?,
      createdAt: parseTimestamp(
        map['created_at'],
        fallback: DateTime.fromMillisecondsSinceEpoch(0),
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'feedback_id': feedbackId,
      'session_id': sessionId,
      'answer_id': answerId,
      'feedback_type': feedbackType,
      'score': score,
      'strengths': strengths,
      'weaknesses': weaknesses,
      'suggestions': suggestions,
      'ideal_answer': idealAnswer,
      'overall_summary': overallSummary,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }

  AiFeedbackModel copyWith({
    String? feedbackId,
    String? sessionId,
    String? answerId,
    String? feedbackType,
    double? score,
    String? strengths,
    String? weaknesses,
    String? suggestions,
    String? idealAnswer,
    String? overallSummary,
    DateTime? createdAt,
  }) {
    return AiFeedbackModel(
      feedbackId: feedbackId ?? this.feedbackId,
      sessionId: sessionId ?? this.sessionId,
      answerId: answerId ?? this.answerId,
      feedbackType: feedbackType ?? this.feedbackType,
      score: score ?? this.score,
      strengths: strengths ?? this.strengths,
      weaknesses: weaknesses ?? this.weaknesses,
      suggestions: suggestions ?? this.suggestions,
      idealAnswer: idealAnswer ?? this.idealAnswer,
      overallSummary: overallSummary ?? this.overallSummary,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
