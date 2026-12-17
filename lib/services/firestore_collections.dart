import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/models.dart';

/// Exact Firestore collection names matching the 7-table Data Dictionary.
abstract final class FirestoreCollectionNames {
  static const String users = 'users';
  static const String jobRoles = 'job_roles';
  static const String interviewSessions = 'interview_sessions';
  static const String interviewQuestions = 'interview_questions';
  static const String userAnswers = 'user_answers';
  static const String aiFeedback = 'ai_feedback';
  static const String interviewHistory = 'interview_history';

  static const List<String> all = [
    users,
    jobRoles,
    interviewSessions,
    interviewQuestions,
    userAnswers,
    aiFeedback,
    interviewHistory,
  ];
}

/// Typed Firestore [CollectionReference] accessors for all 7 collections.
class FirestoreCollections {
  FirestoreCollections({
    FirebaseFirestore? firestore,
    this.databaseId = defaultDatabaseId,
  }) : _injectedDb = firestore;

  /// Provisioned Enterprise Edition Firestore database ID.
  static const String defaultDatabaseId = 'ai-mock-interview';

  final FirebaseFirestore? _injectedDb;
  final String databaseId;

  FirebaseFirestore get db =>
      _injectedDb ??
      FirebaseFirestore.instanceFor(
        app: Firebase.app(),
        databaseId: databaseId,
      );

  CollectionReference<UserModel> get users =>
      db.collection(FirestoreCollectionNames.users).withConverter<UserModel>(
            fromFirestore: (snap, _) => UserModel.fromFirestore(snap),
            toFirestore: (model, _) => model.toMap(),
          );

  CollectionReference<JobRoleModel> get jobRoles => db
      .collection(FirestoreCollectionNames.jobRoles)
      .withConverter<JobRoleModel>(
        fromFirestore: (snap, _) => JobRoleModel.fromFirestore(snap),
        toFirestore: (model, _) => model.toMap(),
      );

  CollectionReference<InterviewSessionModel> get interviewSessions => db
      .collection(FirestoreCollectionNames.interviewSessions)
      .withConverter<InterviewSessionModel>(
        fromFirestore: (snap, _) => InterviewSessionModel.fromFirestore(snap),
        toFirestore: (model, _) => model.toMap(),
      );

  CollectionReference<InterviewQuestionModel> get interviewQuestions => db
      .collection(FirestoreCollectionNames.interviewQuestions)
      .withConverter<InterviewQuestionModel>(
        fromFirestore: (snap, _) => InterviewQuestionModel.fromFirestore(snap),
        toFirestore: (model, _) => model.toMap(),
      );

  CollectionReference<UserAnswerModel> get userAnswers => db
      .collection(FirestoreCollectionNames.userAnswers)
      .withConverter<UserAnswerModel>(
        fromFirestore: (snap, _) => UserAnswerModel.fromFirestore(snap),
        toFirestore: (model, _) => model.toMap(),
      );

  CollectionReference<AiFeedbackModel> get aiFeedback => db
      .collection(FirestoreCollectionNames.aiFeedback)
      .withConverter<AiFeedbackModel>(
        fromFirestore: (snap, _) => AiFeedbackModel.fromFirestore(snap),
        toFirestore: (model, _) => model.toMap(),
      );

  CollectionReference<InterviewHistoryModel> get interviewHistory => db
      .collection(FirestoreCollectionNames.interviewHistory)
      .withConverter<InterviewHistoryModel>(
        fromFirestore: (snap, _) => InterviewHistoryModel.fromFirestore(snap),
        toFirestore: (model, _) => model.toMap(),
      );
}
