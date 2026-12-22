import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../features/live_interview/services/ai_interview_service.dart';
import '../models/models.dart';

/// Serializable snapshot of an in-progress mock interview session.
class SavedInterviewSession {
  const SavedInterviewSession({
    required this.session,
    required this.role,
    required this.questions,
    required this.currentIndex,
    required this.draftAnswers,
    required this.evaluations,
    required this.isMockAiMode,
    required this.savedAt,
  });

  final InterviewSessionModel session;
  final JobRoleModel role;
  final List<InterviewQuestionModel> questions;
  final int currentIndex;
  final Map<int, String> draftAnswers;
  final List<EvaluatedQuestionInput> evaluations;
  final bool isMockAiMode;
  final DateTime savedAt;

  Map<String, dynamic> toJson() {
    return {
      'session': {
        'session_id': session.sessionId,
        'user_id': session.userId,
        'role_id': session.roleId,
        'interview_type': session.interviewType,
        'difficulty_level': session.difficultyLevel,
        'total_questions': session.totalQuestions,
        'overall_score': session.overallScore,
        'started_at': session.startedAt.toIso8601String(),
        'completed_at': session.completedAt?.toIso8601String(),
        'status': session.status,
      },
      'role': role.toMap(),
      'questions': questions.map((q) => q.toMap()).toList(),
      'currentIndex': currentIndex,
      'draftAnswers': {
        for (final entry in draftAnswers.entries) entry.key.toString(): entry.value,
      },
      'evaluations': evaluations
          .map(
            (e) => {
              'questionNumber': e.questionNumber,
              'questionText': e.questionText,
              'userAnswer': e.userAnswer,
              'score': e.score,
              'strengths': e.strengths,
              'weaknesses': e.weaknesses,
            },
          )
          .toList(),
      'isMockAiMode': isMockAiMode,
      'savedAt': savedAt.toIso8601String(),
    };
  }

  factory SavedInterviewSession.fromJson(Map<String, dynamic> json) {
    final sessionMap = Map<String, dynamic>.from(json['session'] as Map);
    final roleMap = Map<String, dynamic>.from(json['role'] as Map);
    final rawQuestions = (json['questions'] as List<dynamic>? ?? const []);
    final questions = rawQuestions
        .whereType<Map>()
        .map((m) => InterviewQuestionModel.fromMap(Map<String, dynamic>.from(m)))
        .toList();

    final rawIndex = (json['currentIndex'] as num?)?.toInt() ?? 0;
    final clampedIndex =
        questions.isEmpty ? 0 : rawIndex.clamp(0, questions.length - 1);

    final rawDrafts = json['draftAnswers'];
    final drafts = <int, String>{};
    if (rawDrafts is Map) {
      rawDrafts.forEach((key, value) {
        final parsedKey = int.tryParse(key.toString());
        if (parsedKey != null && value is String) {
          drafts[parsedKey] = value;
        }
      });
    }

    final rawEvals = (json['evaluations'] as List<dynamic>? ?? const []);
    final evaluations = rawEvals.whereType<Map>().map((m) {
      final map = Map<String, dynamic>.from(m);
      return EvaluatedQuestionInput(
        questionNumber: (map['questionNumber'] as num?)?.toInt() ?? 0,
        questionText: (map['questionText'] as String?) ?? '',
        userAnswer: (map['userAnswer'] as String?) ?? '',
        score: (map['score'] as num?)?.toDouble() ?? 0.0,
        strengths: (map['strengths'] as String?) ?? '',
        weaknesses: (map['weaknesses'] as String?) ?? '',
      );
    }).toList();

    final savedAtRaw = json['savedAt'];
    final savedAt = (savedAtRaw is String ? DateTime.tryParse(savedAtRaw) : null) ??
        DateTime.now();

    return SavedInterviewSession(
      session: InterviewSessionModel.fromMap(sessionMap),
      role: JobRoleModel.fromMap(roleMap),
      questions: questions,
      currentIndex: clampedIndex,
      draftAnswers: drafts,
      evaluations: evaluations,
      isMockAiMode: (json['isMockAiMode'] as bool?) ?? false,
      savedAt: savedAt,
    );
  }
}

/// Local persistence service storing all unfinished mock interviews per user.
class InterviewSessionStorage {
  const InterviewSessionStorage();

  static String _listKeyForUser(String userId) => 'in_progress_interviews_$userId';
  static String _legacyKeyForUser(String userId) => 'in_progress_interview_$userId';

  Future<List<SavedInterviewSession>> loadSessions(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final listKey = _listKeyForUser(userId);
    final legacyKey = _legacyKeyForUser(userId);

    final sessions = <SavedInterviewSession>[];
    var needsWrite = false;

    final rawList = prefs.getString(listKey);
    if (rawList != null && rawList.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawList);
        if (decoded is List) {
          for (final entry in decoded) {
            if (entry is! Map) {
              needsWrite = true;
              continue;
            }
            try {
              final parsed = SavedInterviewSession.fromJson(
                Map<String, dynamic>.from(entry),
              );
              if (parsed.questions.isNotEmpty &&
                  parsed.session.status != SessionStatuses.completed) {
                sessions.add(parsed);
              } else {
                needsWrite = true;
              }
            } catch (_) {
              needsWrite = true;
            }
          }
        } else {
          await prefs.remove(listKey);
        }
      } catch (_) {
        await prefs.remove(listKey);
      }
    }

    // Migrate legacy single-session key transparently so existing users keep it.
    final rawLegacy = prefs.getString(legacyKey);
    if (rawLegacy != null && rawLegacy.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawLegacy);
        if (decoded is Map<String, dynamic>) {
          final parsed = SavedInterviewSession.fromJson(decoded);
          final alreadyExists = sessions.any(
            (s) => s.session.sessionId == parsed.session.sessionId,
          );
          if (!alreadyExists &&
              parsed.questions.isNotEmpty &&
              parsed.session.status != SessionStatuses.completed) {
            sessions.add(parsed);
            needsWrite = true;
          }
        }
      } catch (_) {
        // Ignore corrupted legacy entry.
      }
      await prefs.remove(legacyKey);
    }

    sessions.sort((a, b) => b.savedAt.compareTo(a.savedAt));
    if (needsWrite) {
      await _writeList(prefs, userId, sessions);
    }
    return sessions;
  }

  Future<void> upsertSession(SavedInterviewSession data) async {
    final userId = data.session.userId;
    final sessions = await loadSessions(userId);
    final updated = [
      data,
      ...sessions.where((s) => s.session.sessionId != data.session.sessionId),
    ];
    updated.sort((a, b) => b.savedAt.compareTo(a.savedAt));

    final prefs = await SharedPreferences.getInstance();
    await _writeList(prefs, userId, updated);
  }

  Future<void> removeSession(String userId, String sessionId) async {
    final sessions = await loadSessions(userId);
    final filtered =
        sessions.where((s) => s.session.sessionId != sessionId).toList();
    final prefs = await SharedPreferences.getInstance();
    await _writeList(prefs, userId, filtered);
  }

  Future<void> clearAllSessions(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_listKeyForUser(userId));
    await prefs.remove(_legacyKeyForUser(userId));
  }

  Future<void> _writeList(
    SharedPreferences prefs,
    String userId,
    List<SavedInterviewSession> sessions,
  ) async {
    final key = _listKeyForUser(userId);
    if (sessions.isEmpty) {
      await prefs.remove(key);
      return;
    }
    final encoded = jsonEncode(sessions.map((s) => s.toJson()).toList());
    await prefs.setString(key, encoded);
  }
}
