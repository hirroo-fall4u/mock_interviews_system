import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_converters.dart';

/// Supported `interview_type` values for `interview_sessions`.
abstract final class InterviewTypes {
  static const String technicalOrDomain = 'Technical / Domain';
  static const String hrOrBehavioral = 'HR / Behavioral';
  static const String mixed = 'Mixed';

  static const List<String> all = [
    technicalOrDomain,
    hrOrBehavioral,
    mixed,
  ];
}

/// Supported `difficulty_level` values for `interview_sessions`.
abstract final class DifficultyLevels {
  static const String easy = 'Easy';
  static const String medium = 'Medium';
  static const String hard = 'Hard';

  static const List<String> all = [easy, medium, hard];
}

/// Supported `status` values for `interview_sessions`.
abstract final class SessionStatuses {
  static const String inProgress = 'In Progress';
  static const String completed = 'Completed';

  static const List<String> all = [inProgress, completed];
}

/// Firestore model for the `interview_sessions` collection.
class InterviewSessionModel {
  const InterviewSessionModel({
    required this.sessionId,
    required this.userId,
    required this.roleId,
    required this.interviewType,
    required this.difficultyLevel,
    required this.totalQuestions,
    this.overallScore = 0,
    required this.startedAt,
    this.completedAt,
    required this.status,
  });

  final String sessionId;
  final String userId;
  final String roleId;
  final String interviewType;
  final String difficultyLevel;
  final int totalQuestions;
  final double overallScore;
  final DateTime startedAt;
  final DateTime? completedAt;
  final String status;

  factory InterviewSessionModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return InterviewSessionModel.fromMap(data, documentId: doc.id);
  }

  factory InterviewSessionModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    return InterviewSessionModel(
      sessionId: (map['session_id'] as String?) ?? documentId ?? '',
      userId: (map['user_id'] as String?) ?? '',
      roleId: (map['role_id'] as String?) ?? '',
      interviewType: (map['interview_type'] as String?) ?? '',
      difficultyLevel: (map['difficulty_level'] as String?) ?? '',
      totalQuestions: (map['total_questions'] as num?)?.toInt() ?? 0,
      overallScore: (map['overall_score'] as num?)?.toDouble() ?? 0,
      startedAt: parseTimestamp(
        map['started_at'],
        fallback: DateTime.fromMillisecondsSinceEpoch(0),
      ),
      completedAt: parseNullableTimestamp(map['completed_at']),
      status: (map['status'] as String?) ?? SessionStatuses.inProgress,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'session_id': sessionId,
      'user_id': userId,
      'role_id': roleId,
      'interview_type': interviewType,
      'difficulty_level': difficultyLevel,
      'total_questions': totalQuestions,
      'overall_score': overallScore,
      'started_at': Timestamp.fromDate(startedAt),
      'completed_at':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'status': status,
    };
  }

  InterviewSessionModel copyWith({
    String? sessionId,
    String? userId,
    String? roleId,
    String? interviewType,
    String? difficultyLevel,
    int? totalQuestions,
    double? overallScore,
    DateTime? startedAt,
    DateTime? completedAt,
    String? status,
  }) {
    return InterviewSessionModel(
      sessionId: sessionId ?? this.sessionId,
      userId: userId ?? this.userId,
      roleId: roleId ?? this.roleId,
      interviewType: interviewType ?? this.interviewType,
      difficultyLevel: difficultyLevel ?? this.difficultyLevel,
      totalQuestions: totalQuestions ?? this.totalQuestions,
      overallScore: overallScore ?? this.overallScore,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      status: status ?? this.status,
    );
  }
}
