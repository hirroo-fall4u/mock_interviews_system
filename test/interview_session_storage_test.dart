import 'dart:convert';

import 'package:ai_mock_interview/data/preset_job_roles.dart';
import 'package:ai_mock_interview/features/live_interview/services/ai_interview_service.dart';
import 'package:ai_mock_interview/models/models.dart';
import 'package:ai_mock_interview/services/interview_session_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const storage = InterviewSessionStorage();
  final flutterRole =
      kPresetJobRoles.firstWhere((r) => r.roleId == 'flutter_dev');
  final marketingRole =
      kPresetJobRoles.firstWhere((r) => r.roleId == 'digital_marketing_exec');

  SavedInterviewSession buildSample({
    required String sessionId,
    required JobRoleModel role,
    required DateTime savedAt,
    String userId = 'uid_1',
    int currentIndex = 0,
    int totalQuestions = 5,
    String difficulty = DifficultyLevels.medium,
  }) {
    return SavedInterviewSession(
      session: InterviewSessionModel(
        sessionId: sessionId,
        userId: userId,
        roleId: role.roleId,
        interviewType: InterviewTypes.technicalOrDomain,
        difficultyLevel: difficulty,
        totalQuestions: totalQuestions,
        overallScore: 0,
        startedAt: savedAt,
        completedAt: null,
        status: SessionStatuses.inProgress,
      ),
      role: role,
      questions: List.generate(
        totalQuestions,
        (i) => InterviewQuestionModel(
          questionId: '${sessionId}_q${i + 1}',
          sessionId: sessionId,
          questionText: 'Sample question ${i + 1}',
          questionNumber: i + 1,
        ),
      ),
      currentIndex: currentIndex,
      draftAnswers: {currentIndex: 'Draft for Q${currentIndex + 1}'},
      evaluations: const [
        EvaluatedQuestionInput(
          questionNumber: 1,
          questionText: 'Sample question 1',
          userAnswer: 'Answer 1',
          score: 8.0,
          strengths: 'Clear',
          weaknesses: 'Brief',
        ),
      ],
      isMockAiMode: true,
      savedAt: savedAt,
    );
  }

  test('returns empty list on fresh install', () async {
    expect(await storage.loadSessions('uid_1'), isEmpty);
  });

  test('keeps multiple unfinished sessions sorted by most recent and removes only one', () async {
    final first = buildSample(
      sessionId: 'sess_1',
      role: flutterRole,
      currentIndex: 0,
      totalQuestions: 10,
      savedAt: DateTime.utc(2026, 12, 21, 8, 0),
    );
    final second = buildSample(
      sessionId: 'sess_2',
      role: marketingRole,
      currentIndex: 2,
      totalQuestions: 10,
      savedAt: DateTime.utc(2026, 12, 21, 9, 0),
    );

    await storage.upsertSession(first);
    await storage.upsertSession(second);

    final loaded = await storage.loadSessions('uid_1');
    expect(loaded, hasLength(2));
    expect(loaded[0].session.sessionId, 'sess_2');
    expect(loaded[1].session.sessionId, 'sess_1');

    // Update sess_1 progress without losing sess_2.
    final updatedFirst = buildSample(
      sessionId: 'sess_1',
      role: flutterRole,
      currentIndex: 3,
      totalQuestions: 10,
      savedAt: DateTime.utc(2026, 12, 21, 10, 0),
    );
    await storage.upsertSession(updatedFirst);

    final afterUpdate = await storage.loadSessions('uid_1');
    expect(afterUpdate, hasLength(2));
    expect(afterUpdate[0].session.sessionId, 'sess_1');
    expect(afterUpdate[0].currentIndex, 3);
    expect(afterUpdate[1].session.sessionId, 'sess_2');

    // Other users should not see uid_1's saved sessions.
    expect(await storage.loadSessions('uid_2'), isEmpty);

    // Removing one keeps the other.
    await storage.removeSession('uid_1', 'sess_2');
    final afterRemove = await storage.loadSessions('uid_1');
    expect(afterRemove, hasLength(1));
    expect(afterRemove.first.session.sessionId, 'sess_1');

    await storage.clearAllSessions('uid_1');
    expect(await storage.loadSessions('uid_1'), isEmpty);
  });

  test('migrates legacy single-session key into list', () async {
    final legacy = buildSample(
      sessionId: 'sess_legacy',
      role: flutterRole,
      currentIndex: 1,
      totalQuestions: 5,
      savedAt: DateTime.utc(2026, 12, 21, 7, 0),
    );
    SharedPreferences.setMockInitialValues({
      'in_progress_interview_uid_1': jsonEncode(legacy.toJson()),
    });

    final loaded = await storage.loadSessions('uid_1');
    expect(loaded, hasLength(1));
    expect(loaded.first.session.sessionId, 'sess_legacy');
    expect(loaded.first.currentIndex, 1);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('in_progress_interview_uid_1'), isNull);
  });

  test('safely clears corrupted JSON without throwing', () async {
    SharedPreferences.setMockInitialValues({
      'in_progress_interviews_uid_1': '{not valid json',
    });
    expect(await storage.loadSessions('uid_1'), isEmpty);
  });
}
