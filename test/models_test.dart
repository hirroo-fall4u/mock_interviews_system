import 'package:ai_mock_interview/data/preset_job_roles.dart';
import 'package:ai_mock_interview/models/models.dart';
import 'package:ai_mock_interview/services/firestore_collections.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FirestoreCollectionNames', () {
    test('defines all 7 required collection names', () {
      expect(
        FirestoreCollectionNames.all,
        equals([
          'users',
          'job_roles',
          'interview_sessions',
          'interview_questions',
          'user_answers',
          'ai_feedback',
          'interview_history',
        ]),
      );
    });
  });

  group('Data Dictionary models round-trip', () {
    final now = DateTime.utc(2026, 12, 15, 12, 0, 0);

    test('UserModel serializes and deserializes all fields', () {
      final user = UserModel(
        userId: 'uid_123',
        fullName: 'Aarav Sharma',
        email: 'aarav@example.com',
        phone: '+91-9876543210',
        createdAt: now,
      );

      final map = user.toMap();
      expect(map['created_at'], isA<Timestamp>());

      final decoded = UserModel.fromMap(map);
      expect(decoded.userId, user.userId);
      expect(decoded.fullName, user.fullName);
      expect(decoded.email, user.email);
      expect(decoded.phone, user.phone);
      expect(decoded.createdAt.toUtc(), now);
    });

    test('JobRoleModel & kPresetJobRoles cover all 8 sectors', () {
      expect(InterviewSectors.all, hasLength(8));
      final coveredSectors = kPresetJobRoles.map((r) => r.sectorName).toSet();
      expect(coveredSectors, containsAll(InterviewSectors.all));

      const role = JobRoleModel(
        roleId: 'bank_po',
        sectorName: InterviewSectors.bankingAndFinance,
        roleName: 'Bank PO (IBPS / SBI)',
        keywords: ['Banking Awareness', 'RBI Policies'],
      );
      final decoded = JobRoleModel.fromMap(role.toMap());
      expect(decoded.roleId, 'bank_po');
      expect(decoded.isCustom, isFalse);
      expect(decoded.createdBy, isNull);
      expect(decoded.isActive, isTrue);
      expect(decoded.keywords, ['Banking Awareness', 'RBI Policies']);
    });

    test('InterviewSessionModel serializes and deserializes', () {
      final session = InterviewSessionModel(
        sessionId: 'sess_1',
        userId: 'uid_123',
        roleId: 'flutter_dev',
        interviewType: InterviewTypes.technicalOrDomain,
        difficultyLevel: DifficultyLevels.medium,
        totalQuestions: 5,
        overallScore: 8.5,
        startedAt: now,
        completedAt: now.add(const Duration(minutes: 15)),
        status: SessionStatuses.completed,
      );

      final decoded = InterviewSessionModel.fromMap(session.toMap());
      expect(decoded.sessionId, 'sess_1');
      expect(decoded.totalQuestions, 5);
      expect(decoded.overallScore, 8.5);
      expect(decoded.status, SessionStatuses.completed);
      expect(decoded.completedAt, isNotNull);
    });

    test('InterviewQuestionModel serializes and deserializes', () {
      const question = InterviewQuestionModel(
        questionId: 'q_1',
        sessionId: 'sess_1',
        questionText: 'Explain Flutter widget tree vs element tree.',
        questionNumber: 1,
      );

      final decoded = InterviewQuestionModel.fromMap(question.toMap());
      expect(decoded.questionId, 'q_1');
      expect(decoded.sessionId, 'sess_1');
      expect(decoded.questionNumber, 1);
    });

    test('UserAnswerModel serializes and deserializes', () {
      final answer = UserAnswerModel(
        answerId: 'ans_1',
        questionId: 'q_1',
        answerText: 'Widgets are immutable descriptions of UI.',
        answeredAt: now,
      );

      final decoded = UserAnswerModel.fromMap(answer.toMap());
      expect(decoded.answerId, 'ans_1');
      expect(decoded.questionId, 'q_1');
      expect(decoded.answeredAt.toUtc(), now);
    });

    test('AiFeedbackModel handles individual and overall types', () {
      final individual = AiFeedbackModel(
        feedbackId: 'fb_1',
        sessionId: 'sess_1',
        answerId: 'ans_1',
        feedbackType: FeedbackTypes.individual,
        score: 8.0,
        strengths: 'Clear definition',
        weaknesses: 'Missed RenderObject',
        suggestions: 'Mention RenderObject layer',
        idealAnswer: 'Widgets describe config; Elements manage lifecycle.',
        createdAt: now,
      );
      final overall = AiFeedbackModel(
        feedbackId: 'fb_overall',
        sessionId: 'sess_1',
        feedbackType: FeedbackTypes.overall,
        score: 8.2,
        strengths: 'Strong fundamentals',
        weaknesses: 'Needs deeper examples',
        suggestions: 'Practice system architecture',
        overallSummary: 'Solid overall performance.',
        createdAt: now,
      );

      final decodedInd = AiFeedbackModel.fromMap(individual.toMap());
      final decodedOv = AiFeedbackModel.fromMap(overall.toMap());
      expect(decodedInd.feedbackType, FeedbackTypes.individual);
      expect(decodedInd.idealAnswer, isNotNull);
      expect(decodedInd.overallSummary, isNull);
      expect(decodedOv.feedbackType, FeedbackTypes.overall);
      expect(decodedOv.answerId, isNull);
      expect(decodedOv.overallSummary, isNotNull);
    });

    test('InterviewHistoryModel serializes and deserializes', () {
      final history = InterviewHistoryModel(
        historyId: 'hist_1',
        sessionId: 'sess_1',
        overallFeedbackId: 'fb_overall',
        totalQuestions: 5,
        correctAnswers: 4,
        incorrectAnswers: 1,
        totalScore: 8.2,
        generatedAt: now,
      );

      final decoded = InterviewHistoryModel.fromMap(history.toMap());
      expect(decoded.historyId, 'hist_1');
      expect(decoded.correctAnswers, 4);
      expect(decoded.incorrectAnswers, 1);
      expect(decoded.totalScore, 8.2);
    });
  });
}
