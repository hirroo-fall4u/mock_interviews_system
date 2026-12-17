import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/validators.dart';
import '../../../models/models.dart';
import '../../../services/firestore_service.dart';
import '../services/ai_interview_service.dart';

/// State controller managing the active Live AI Interview workflow end-to-end.
class LiveInterviewProvider extends ChangeNotifier {
  LiveInterviewProvider({
    FirestoreService? firestoreService,
    AiInterviewService? aiService,
  })  : _firestore = firestoreService ?? FirestoreService(),
        _aiService = aiService ?? InterviewAiCoordinator();

  final FirestoreService _firestore;
  final AiInterviewService _aiService;

  InterviewSessionModel? _session;
  JobRoleModel? _role;
  List<InterviewQuestionModel> _questions = const [];
  final Map<int, String> _draftAnswers = {};
  final List<EvaluatedQuestionInput> _evaluations = [];

  int _currentIndex = 0;
  bool _isStarting = false;
  bool _isSubmitting = false;
  bool _isMockAiMode = false;
  String? _errorMessage;

  InterviewSessionModel? get session => _session;
  JobRoleModel? get role => _role;
  List<InterviewQuestionModel> get questions => _questions;
  int get currentIndex => _currentIndex;
  int get totalQuestions => _questions.length;
  bool get isStarting => _isStarting;
  bool get isSubmitting => _isSubmitting;
  bool get isMockAiMode => _isMockAiMode;
  String? get errorMessage => _errorMessage;
  bool get hasActiveSession => _session != null && _questions.isNotEmpty;

  InterviewQuestionModel? get currentQuestion {
    if (_currentIndex < 0 || _currentIndex >= _questions.length) return null;
    return _questions[_currentIndex];
  }

  bool get isLastQuestion =>
      _questions.isNotEmpty && _currentIndex == _questions.length - 1;

  double get progress {
    if (_questions.isEmpty) return 0;
    return (_currentIndex + 1) / _questions.length;
  }

  String draftForCurrentQuestion() => _draftAnswers[_currentIndex] ?? '';

  void updateDraftAnswer(String text) {
    _draftAnswers[_currentIndex] = text;
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  /// Generates interview questions and persists the new session in Firestore.
  Future<bool> startInterview({
    required String userId,
    required JobRoleModel role,
    required String difficultyLevel,
    required String interviewType,
    required int totalQuestions,
  }) async {
    _resetInternal();
    _isStarting = true;
    _role = role;
    notifyListeners();

    try {
      final batch = await _aiService.generateQuestions(
        role: role,
        difficultyLevel: difficultyLevel,
        interviewType: interviewType,
        totalQuestions: totalQuestions,
      );
      _isMockAiMode = batch.isMock;

      final now = DateTime.now();
      final sessionId = 'sess_${now.millisecondsSinceEpoch}';
      final session = InterviewSessionModel(
        sessionId: sessionId,
        userId: userId,
        roleId: role.roleId,
        interviewType: interviewType,
        difficultyLevel: difficultyLevel,
        totalQuestions: totalQuestions,
        overallScore: 0,
        startedAt: now,
        completedAt: null,
        status: SessionStatuses.inProgress,
      );

      final questionModels = batch.questions
          .map(
            (q) => InterviewQuestionModel(
              questionId:
                  FirestoreService.questionDocId(sessionId, q.questionNumber),
              sessionId: sessionId,
              questionText: q.questionText,
              questionNumber: q.questionNumber,
            ),
          )
          .toList();

      await _firestore.createSession(session);
      await _firestore.saveSessionQuestions(questionModels);

      _session = session;
      _questions = questionModels;
      _currentIndex = 0;
      return true;
    } catch (e) {
      _errorMessage = AppValidators.friendlyError(e);
      return false;
    } finally {
      _isStarting = false;
      notifyListeners();
    }
  }

  /// Submits and evaluates the current answer.
  ///
  /// Returns the completed `sessionId` once the final question is processed,
  /// or `null` when advancing to the next question or if an error occurred.
  Future<String?> submitCurrentAnswer(String answerText) async {
    if (_isSubmitting) return null;
    final session = _session;
    final role = _role;
    final question = currentQuestion;
    if (session == null || role == null || question == null) {
      _errorMessage = 'Interview session is not ready.';
      notifyListeners();
      return null;
    }

    final trimmed = answerText.trim();
    _draftAnswers[_currentIndex] = answerText;
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Reuse already-evaluated result if user is retrying after a network drop.
      EvaluatedQuestionInput? existingEval;
      for (final item in _evaluations) {
        if (item.questionNumber == question.questionNumber) {
          existingEval = item;
          break;
        }
      }

      AnswerEvaluationResult? evalResult;
      if (existingEval == null) {
        evalResult = await _aiService.evaluateAnswer(
          role: role,
          difficultyLevel: session.difficultyLevel,
          interviewType: session.interviewType,
          questionText: question.questionText,
          userAnswer: trimmed,
        );
        if (evalResult.isMock) {
          _isMockAiMode = true;
        }
      }

      final now = DateTime.now();
      final answerId = FirestoreService.answerDocId(question.questionId);
      final answerModel = UserAnswerModel(
        answerId: answerId,
        questionId: question.questionId,
        answerText: trimmed,
        answeredAt: now,
      );
      await _firestore.saveUserAnswer(answerModel);

      if (evalResult != null) {
        final fbId =
            FirestoreService.individualFeedbackDocId(question.questionId);
        final fbModel = AiFeedbackModel(
          feedbackId: fbId,
          sessionId: session.sessionId,
          answerId: answerId,
          feedbackType: FeedbackTypes.individual,
          score: evalResult.score,
          strengths: evalResult.strengths,
          weaknesses: evalResult.weaknesses,
          suggestions: evalResult.suggestions,
          idealAnswer: evalResult.idealAnswer,
          overallSummary: null,
          createdAt: now,
        );
        await _firestore.saveFeedback(fbModel);

        _evaluations.add(
          EvaluatedQuestionInput(
            questionNumber: question.questionNumber,
            questionText: question.questionText,
            userAnswer: trimmed,
            score: evalResult.score,
            strengths: evalResult.strengths,
            weaknesses: evalResult.weaknesses,
          ),
        );
      }

      if (!isLastQuestion) {
        _currentIndex++;
        return null;
      }

      // Final question submitted -> generate overall summary & complete session.
      final summary = await _aiService.generateOverallSummary(
        role: role,
        difficultyLevel: session.difficultyLevel,
        interviewType: session.interviewType,
        evaluations: _evaluations,
      );
      if (summary.isMock) {
        _isMockAiMode = true;
      }

      final completedAt = DateTime.now();
      final overallFbId =
          FirestoreService.overallFeedbackDocId(session.sessionId);
      final overallFb = AiFeedbackModel(
        feedbackId: overallFbId,
        sessionId: session.sessionId,
        answerId: null,
        feedbackType: FeedbackTypes.overall,
        score: summary.overallScore,
        strengths: summary.strengths,
        weaknesses: summary.weaknesses,
        suggestions: summary.improvementTips,
        idealAnswer: null,
        overallSummary: summary.overallSummary,
        createdAt: completedAt,
      );
      await _firestore.saveFeedback(overallFb);

      await _firestore.completeSession(
        sessionId: session.sessionId,
        overallScore: summary.overallScore,
        completedAt: completedAt,
      );

      final correctCount = _evaluations
          .where((e) => e.score >= AppConstants.passingQuestionScore)
          .length;
      final incorrectCount = _questions.length - correctCount;

      final history = InterviewHistoryModel(
        historyId: FirestoreService.historyDocId(session.sessionId),
        sessionId: session.sessionId,
        overallFeedbackId: overallFbId,
        totalQuestions: _questions.length,
        correctAnswers: correctCount,
        incorrectAnswers: incorrectCount < 0 ? 0 : incorrectCount,
        totalScore: summary.overallScore,
        generatedAt: completedAt,
      );
      await _firestore.saveInterviewHistory(history);

      final completedSessionId = session.sessionId;
      return completedSessionId;
    } catch (e) {
      _errorMessage = AppValidators.friendlyError(e);
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  void abandonSession() {
    _resetInternal();
    notifyListeners();
  }

  void _resetInternal() {
    _session = null;
    _role = null;
    _questions = const [];
    _draftAnswers.clear();
    _evaluations.clear();
    _currentIndex = 0;
    _isStarting = false;
    _isSubmitting = false;
    _isMockAiMode = false;
    _errorMessage = null;
  }
}
