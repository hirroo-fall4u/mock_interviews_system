import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/preset_job_roles.dart';
import '../models/models.dart';
import 'firestore_collections.dart';

/// Repository service providing CRUD and query helpers across all 7 Firestore collections.
class FirestoreService {
  FirestoreService({
    FirebaseFirestore? firestore,
    String databaseId = FirestoreCollections.defaultDatabaseId,
  }) : collections = FirestoreCollections(
          firestore: firestore,
          databaseId: databaseId,
        );

  final FirestoreCollections collections;

  // Deterministic document ID helpers to prevent duplicates and allow direct doc gets.
  static String questionDocId(String sessionId, int questionNumber) =>
      '${sessionId}_q$questionNumber';
  static String answerDocId(String questionId) => '${questionId}_ans';
  static String individualFeedbackDocId(String questionId) => '${questionId}_fb';
  static String overallFeedbackDocId(String sessionId) =>
      '${sessionId}_fb_overall';
  static String historyDocId(String sessionId) => '${sessionId}_history';

  // ---------------------------------------------------------------------------
  // 1. users
  // ---------------------------------------------------------------------------

  Future<void> upsertUser(UserModel user) {
    return collections.users.doc(user.userId).set(user, SetOptions(merge: true));
  }

  Future<UserModel?> getUser(String userId) async {
    final snap = await collections.users.doc(userId).get();
    return snap.data();
  }

  Future<void> updateUserProfile({
    required String userId,
    required String fullName,
    String? phone,
  }) {
    final trimmedPhone = phone?.trim();
    return collections.db
        .collection(FirestoreCollectionNames.users)
        .doc(userId)
        .update({
      'full_name': fullName.trim(),
      'phone': (trimmedPhone == null || trimmedPhone.isEmpty)
          ? null
          : trimmedPhone,
    });
  }

  // ---------------------------------------------------------------------------
  // 2. job_roles
  // ---------------------------------------------------------------------------

  /// Seeds all preset [kPresetJobRoles] idempotently using a batch write.
  Future<void> seedPresetJobRoles() async {
    final batch = collections.db.batch();
    for (final role in kPresetJobRoles) {
      batch.set(collections.jobRoles.doc(role.roleId), role);
    }
    await batch.commit();
  }

  Future<void> upsertJobRole(JobRoleModel role) {
    return collections.jobRoles.doc(role.roleId).set(role);
  }

  Future<JobRoleModel?> getJobRole(String roleId) async {
    final snap = await collections.jobRoles.doc(roleId).get();
    return snap.data();
  }

  Future<List<JobRoleModel>> getActivePresetRoles({String? sectorName}) async {
    Query<JobRoleModel> query = collections.jobRoles
        .where('is_custom', isEqualTo: false)
        .where('is_active', isEqualTo: true);
    if (sectorName != null) {
      query = query.where('sector_name', isEqualTo: sectorName);
    }
    final snap = await query.get();
    return snap.docs.map((d) => d.data()).toList();
  }

  Future<List<JobRoleModel>> getUserCustomRoles(String userId) async {
    final snap = await collections.jobRoles
        .where('is_custom', isEqualTo: true)
        .where('created_by', isEqualTo: userId)
        .where('is_active', isEqualTo: true)
        .get();
    return snap.docs.map((d) => d.data()).toList();
  }

  /// Loads active preset roles + user's custom roles, falling back to [kPresetJobRoles].
  Future<List<JobRoleModel>> getAllRolesForUser(String userId) async {
    final results = await Future.wait([
      getActivePresetRoles(),
      getUserCustomRoles(userId),
    ]);
    final preset = results[0];
    final custom = results[1];

    final merged = <String, JobRoleModel>{
      for (final r in kPresetJobRoles) r.roleId: r,
      for (final r in preset) r.roleId: r,
      for (final r in custom) r.roleId: r,
    };
    return merged.values.toList();
  }

  /// Creates and persists a custom role under `job_roles` owned by [userId].
  Future<JobRoleModel> createCustomJobRole({
    required String userId,
    required String sectorName,
    required String roleName,
    List<String>? keywords,
  }) async {
    final slug = roleName
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final roleId =
        'custom_${slug.isEmpty ? 'role' : slug}_${DateTime.now().millisecondsSinceEpoch}';
    final trimmedRole = roleName.trim();
    final safeRoleName =
        trimmedRole.length > 150 ? trimmedRole.substring(0, 150) : trimmedRole;
    final cleanKeywords = (keywords == null || keywords.isEmpty)
        ? [safeRoleName, sectorName]
        : keywords
            .map((k) => k.trim())
            .where((k) => k.isNotEmpty)
            .map((k) => k.length > 80 ? k.substring(0, 80) : k)
            .take(20)
            .toList();

    final role = JobRoleModel(
      roleId: roleId.substring(0, roleId.length.clamp(1, 128)),
      sectorName: sectorName,
      roleName: safeRoleName,
      keywords: cleanKeywords,
      isCustom: true,
      createdBy: userId,
      isActive: true,
    );
    await upsertJobRole(role);
    return role;
  }

  // ---------------------------------------------------------------------------
  // 3. interview_sessions
  // ---------------------------------------------------------------------------

  Future<void> createSession(InterviewSessionModel session) {
    return collections.interviewSessions.doc(session.sessionId).set(session);
  }

  Future<InterviewSessionModel?> getSession(String sessionId) async {
    final snap = await collections.interviewSessions.doc(sessionId).get();
    return snap.data();
  }

  Future<void> completeSession({
    required String sessionId,
    required double overallScore,
    DateTime? completedAt,
  }) {
    return collections.db
        .collection(FirestoreCollectionNames.interviewSessions)
        .doc(sessionId)
        .update({
      'overall_score': overallScore,
      'completed_at': Timestamp.fromDate(completedAt ?? DateTime.now()),
      'status': SessionStatuses.completed,
    });
  }

  Future<List<InterviewSessionModel>> getUserSessions(String userId) async {
    final snap = await collections.interviewSessions
        .where('user_id', isEqualTo: userId)
        .orderBy('started_at', descending: true)
        .get();
    return snap.docs.map((d) => d.data()).toList();
  }

  // ---------------------------------------------------------------------------
  // 4. interview_questions
  // ---------------------------------------------------------------------------

  Future<void> saveSessionQuestions(
    List<InterviewQuestionModel> questions,
  ) async {
    final batch = collections.db.batch();
    for (final question in questions) {
      batch.set(
        collections.interviewQuestions.doc(question.questionId),
        question,
      );
    }
    await batch.commit();
  }

  Future<List<InterviewQuestionModel>> getSessionQuestions(
    String sessionId, {
    int? expectedCount,
  }) async {
    if (expectedCount != null && expectedCount > 0) {
      final directSnaps = await Future.wait(
        List.generate(
          expectedCount,
          (i) => collections.interviewQuestions
              .doc(questionDocId(sessionId, i + 1))
              .get(),
        ),
      );
      final directList = directSnaps
          .map((s) => s.data())
          .whereType<InterviewQuestionModel>()
          .toList();
      if (directList.isNotEmpty) {
        directList.sort((a, b) => a.questionNumber.compareTo(b.questionNumber));
        return directList;
      }
    }

    final snap = await collections.interviewQuestions
        .where('session_id', isEqualTo: sessionId)
        .orderBy('question_number')
        .get();
    return snap.docs.map((d) => d.data()).toList();
  }

  // ---------------------------------------------------------------------------
  // 5. user_answers
  // ---------------------------------------------------------------------------

  Future<void> saveUserAnswer(UserAnswerModel answer) {
    return collections.userAnswers.doc(answer.answerId).set(answer);
  }

  Future<UserAnswerModel?> getAnswerForQuestion(String questionId) async {
    final directSnap =
        await collections.userAnswers.doc(answerDocId(questionId)).get();
    if (directSnap.exists && directSnap.data() != null) {
      return directSnap.data();
    }

    final snap = await collections.userAnswers
        .where('question_id', isEqualTo: questionId)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    return snap.docs.first.data();
  }

  // ---------------------------------------------------------------------------
  // 6. ai_feedback
  // ---------------------------------------------------------------------------

  Future<void> saveFeedback(AiFeedbackModel feedback) {
    return collections.aiFeedback.doc(feedback.feedbackId).set(feedback);
  }

  Future<List<AiFeedbackModel>> getSessionFeedback(String sessionId) async {
    final snap = await collections.aiFeedback
        .where('session_id', isEqualTo: sessionId)
        .orderBy('created_at')
        .get();
    return snap.docs.map((d) => d.data()).toList();
  }

  // ---------------------------------------------------------------------------
  // 7. interview_history & Aggregated Result Loaders
  // ---------------------------------------------------------------------------

  Future<void> saveInterviewHistory(InterviewHistoryModel history) {
    return collections.interviewHistory.doc(history.historyId).set(history);
  }

  Future<InterviewHistoryModel?> getHistoryBySession(String sessionId) async {
    final directSnap =
        await collections.interviewHistory.doc(historyDocId(sessionId)).get();
    if (directSnap.exists && directSnap.data() != null) {
      return directSnap.data();
    }

    final snap = await collections.interviewHistory
        .where('session_id', isEqualTo: sessionId)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    return snap.docs.first.data();
  }

  /// Fetches all completed interview summaries for [userId], sorted latest first.
  Future<List<InterviewHistorySummary>> getUserHistorySummaries(
    String userId,
  ) async {
    final sessions = await getUserSessions(userId);
    final completed = sessions
        .where((s) => s.status == SessionStatuses.completed)
        .toList();
    if (completed.isEmpty) return const [];

    final rolesList = await getAllRolesForUser(userId);
    final rolesById = <String, JobRoleModel>{
      for (final r in rolesList) r.roleId: r,
    };

    final summaries = await Future.wait(
      completed.map((session) async {
        final history = await getHistoryBySession(session.sessionId);
        if (history == null) return null;

        AiFeedbackModel? overallFb;
        final overallSnap = await collections.aiFeedback
            .doc(history.overallFeedbackId)
            .get();
        overallFb = overallSnap.data();

        final role = rolesById[session.roleId] ?? await getJobRole(session.roleId);
        return InterviewHistorySummary(
          session: session,
          history: history,
          role: role,
          overallFeedback: overallFb,
        );
      }),
    );

    final valid = summaries.whereType<InterviewHistorySummary>().toList();
    valid.sort((a, b) {
      final aDate = a.session.completedAt ?? a.history.generatedAt;
      final bDate = b.session.completedAt ?? b.history.generatedAt;
      return bDate.compareTo(aDate);
    });
    return valid;
  }

  /// Loads the complete result bundle for [sessionId].
  Future<InterviewResultBundle?> getSessionResultBundle(String sessionId) async {
    final session = await getSession(sessionId);
    if (session == null) return null;

    final roleFuture = getJobRole(session.roleId);
    final historyFuture = getHistoryBySession(sessionId);
    final questionsFuture = getSessionQuestions(
      sessionId,
      expectedCount: session.totalQuestions,
    );

    final role = await roleFuture ??
        kPresetJobRoles.cast<JobRoleModel?>().firstWhere(
              (r) => r?.roleId == session.roleId,
              orElse: () => null,
            );
    final history = await historyFuture;
    final questions = await questionsFuture;

    // Fetch overall feedback directly if linked.
    AiFeedbackModel? overallFeedback;
    if (history != null) {
      final ovSnap =
          await collections.aiFeedback.doc(history.overallFeedbackId).get();
      overallFeedback = ovSnap.data();
    } else {
      final ovSnap = await collections.aiFeedback
          .doc(overallFeedbackDocId(sessionId))
          .get();
      overallFeedback = ovSnap.data();
    }

    // Fetch answers and individual feedbacks per question via direct doc IDs first.
    final reviews = await Future.wait(
      questions.map((q) async {
        final answer = await getAnswerForQuestion(q.questionId);
        final fbSnap = await collections.aiFeedback
            .doc(individualFeedbackDocId(q.questionId))
            .get();
        return QuestionReviewItem(
          question: q,
          answer: answer,
          feedback: fbSnap.data(),
        );
      }),
    );

    // Fallback: if individual feedbacks used non-deterministic IDs, match by answerId.
    if (reviews.any((r) => r.feedback == null)) {
      final allFb = await getSessionFeedback(sessionId);
      overallFeedback ??= allFb
          .cast<AiFeedbackModel?>()
          .firstWhere(
            (f) => f?.feedbackType == FeedbackTypes.overall,
            orElse: () => null,
          );
      final fbByAnswerId = <String, AiFeedbackModel>{
        for (final fb in allFb)
          if (fb.feedbackType == FeedbackTypes.individual && fb.answerId != null)
            fb.answerId!: fb,
      };
      for (var i = 0; i < reviews.length; i++) {
        final item = reviews[i];
        if (item.feedback == null && item.answer != null) {
          final matched = fbByAnswerId[item.answer!.answerId];
          if (matched != null) {
            reviews[i] = QuestionReviewItem(
              question: item.question,
              answer: item.answer,
              feedback: matched,
            );
          }
        }
      }
    }

    return InterviewResultBundle(
      session: session,
      role: role,
      history: history,
      overallFeedback: overallFeedback,
      reviews: reviews,
    );
  }
}
