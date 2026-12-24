import 'package:flutter/foundation.dart';

import '../../../core/utils/score_utils.dart';
import '../../../core/utils/validators.dart';
import '../../../models/interview_result_bundle.dart';
import '../../../services/firestore_service.dart';

/// Shared state for completed interview summaries and Home Dashboard metrics.
class InterviewHistoryProvider extends ChangeNotifier {
  InterviewHistoryProvider({FirestoreService? firestoreService})
      : _firestore = firestoreService ?? FirestoreService();

  final FirestoreService _firestore;

  List<InterviewHistorySummary> _items = const [];
  final Set<String> _deletingSessionIds = {};
  bool _isLoading = false;
  String? _errorMessage;
  String? _loadedForUserId;

  static bool isValidCompletedSummary(InterviewHistorySummary item) {
    final score = item.history.totalScore;
    return item.history.totalQuestions > 0 &&
        item.overallFeedback != null &&
        score.isFinite &&
        score > 0.0 &&
        score <= ScoreUtils.maxScore;
  }

  List<InterviewHistorySummary> get items => _items;
  List<InterviewHistorySummary> get recentThree => _items.take(3).toList();
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasLoaded => _loadedForUserId != null;
  bool isDeletingSession(String sessionId) =>
      _deletingSessionIds.contains(sessionId);

  int get completedCount => _items.length;

  double get averageScore {
    return ScoreUtils.computeAverageScore(
      _items.map((item) => item.history.totalScore),
    );
  }

  Future<void> loadHistory(String userId, {bool force = false}) async {
    if (!force && _loadedForUserId == userId && _items.isNotEmpty) {
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final loaded = await _firestore.getUserHistorySummaries(userId);
      _items = loaded.where(isValidCompletedSummary).toList();
      _loadedForUserId = userId;
    } catch (e) {
      _errorMessage = AppValidators.friendlyError(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Deletes an interview and its related Firestore records, updating Home &
  /// History counts/averages immediately on success.
  ///
  /// Returns `null` on success, or a user-friendly error message on failure.
  Future<String?> deleteInterview(InterviewHistorySummary item) async {
    final sessionId = item.session.sessionId;
    if (_deletingSessionIds.contains(sessionId)) return null;

    _deletingSessionIds.add(sessionId);
    notifyListeners();

    try {
      await _firestore.deleteInterviewSession(
        sessionId: sessionId,
        historyId: item.history.historyId,
        overallFeedbackId: item.history.overallFeedbackId,
        expectedQuestionCount: item.session.totalQuestions,
      );
      _items = _items
          .where((entry) => entry.session.sessionId != sessionId)
          .toList();
      return null;
    } catch (e) {
      return AppValidators.friendlyError(e);
    } finally {
      _deletingSessionIds.remove(sessionId);
      notifyListeners();
    }
  }

  void clear() {
    _items = const [];
    _deletingSessionIds.clear();
    _errorMessage = null;
    _loadedForUserId = null;
    _isLoading = false;
    notifyListeners();
  }
}
