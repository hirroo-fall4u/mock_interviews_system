import 'ai_feedback_model.dart';
import 'interview_history_model.dart';
import 'interview_question_model.dart';
import 'interview_session_model.dart';
import 'job_role_model.dart';
import 'user_answer_model.dart';

/// Combined question, user answer, and individual AI feedback for review UI.
class QuestionReviewItem {
  const QuestionReviewItem({
    required this.question,
    this.answer,
    this.feedback,
  });

  final InterviewQuestionModel question;
  final UserAnswerModel? answer;
  final AiFeedbackModel? feedback;
}

/// Summary card data used across Home Dashboard and Interview History.
class InterviewHistorySummary {
  const InterviewHistorySummary({
    required this.session,
    required this.history,
    this.role,
    this.overallFeedback,
  });

  final InterviewSessionModel session;
  final InterviewHistoryModel history;
  final JobRoleModel? role;
  final AiFeedbackModel? overallFeedback;

  String get displayRoleName => role?.roleName ?? session.roleId;
  String get displaySectorName => role?.sectorName ?? 'General';
}

/// Full interview report bundle displayed on the Interview Result screen.
class InterviewResultBundle {
  const InterviewResultBundle({
    required this.session,
    this.role,
    this.history,
    this.overallFeedback,
    required this.reviews,
  });

  final InterviewSessionModel session;
  final JobRoleModel? role;
  final InterviewHistoryModel? history;
  final AiFeedbackModel? overallFeedback;
  final List<QuestionReviewItem> reviews;

  String get displayRoleName => role?.roleName ?? session.roleId;
  String get displaySectorName => role?.sectorName ?? 'General';
}
