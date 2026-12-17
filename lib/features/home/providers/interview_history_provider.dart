import 'package:flutter/foundation.dart';

import '../../../core/utils/validators.dart';
import '../../../models/interview_result_bundle.dart';
import '../../../services/firestore_service.dart';

/// Shared state for completed interview summaries and Home Dashboard metrics.
class InterviewHistoryProvider extends ChangeNotifier {
  InterviewHistoryProvider({FirestoreService? firestoreService})
      : _firestore = firestoreService ?? FirestoreService();

  final FirestoreService _firestore;

  List<InterviewHistorySummary> _items = const [];
  bool _isLoading = false;
  String? _errorMessage;
  String? _loadedForUserId;

  List<InterviewHistorySummary> get items => _items;
  List<InterviewHistorySummary> get recentThree => _items.take(3).toList();
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasLoaded => _loadedForUserId != null;

  int get completedCount => _items.length;

  double get averageScore {
    if (_items.isEmpty) return 0.0;
    final sum = _items.fold<double>(
      0.0,
      (acc, item) => acc + item.history.totalScore,
    );
    return double.parse((sum / _items.length).toStringAsFixed(1));
  }

  Future<void> loadHistory(String userId, {bool force = false}) async {
    if (!force && _loadedForUserId == userId && _items.isNotEmpty) {
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _items = await _firestore.getUserHistorySummaries(userId);
      _loadedForUserId = userId;
    } catch (e) {
      _errorMessage = AppValidators.friendlyError(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clear() {
    _items = const [];
    _errorMessage = null;
    _loadedForUserId = null;
    _isLoading = false;
    notifyListeners();
  }
}
