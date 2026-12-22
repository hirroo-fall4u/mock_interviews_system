import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/validators.dart';
import '../../../data/preset_job_roles.dart';
import '../../../models/models.dart';
import '../../../services/firestore_service.dart';

/// State controller for the Interview Setup screen.
class InterviewSetupProvider extends ChangeNotifier {
  InterviewSetupProvider({FirestoreService? firestoreService})
      : _firestore = firestoreService ?? FirestoreService() {
    _allRoles = List<JobRoleModel>.from(kPresetJobRoles);
    _selectDefaultRoleForSector(_selectedSectorName);
  }

  final FirestoreService _firestore;

  List<JobRoleModel> _allRoles = const [];
  String _selectedSectorName = InterviewSectors.itAndEngineering;
  JobRoleModel? _selectedRole;
  String _difficultyLevel = DifficultyLevels.medium;
  String _interviewType = InterviewTypes.technicalOrDomain;
  int _questionCount = 8;
  bool _isCustomQuestionCount = false;

  bool _isLoadingRoles = false;
  bool _isSavingCustomRole = false;
  String? _errorMessage;

  String get selectedSectorName => _selectedSectorName;
  JobRoleModel? get selectedRole => _selectedRole;
  String get difficultyLevel => _difficultyLevel;
  String get interviewType => _interviewType;
  int get questionCount => _questionCount;
  bool get isCustomQuestionCount => _isCustomQuestionCount;
  bool get isLoadingRoles => _isLoadingRoles;
  bool get isSavingCustomRole => _isSavingCustomRole;
  String? get errorMessage => _errorMessage;

  List<JobRoleModel> get rolesForSelectedSector {
    return _allRoles
        .where((r) => r.sectorName == _selectedSectorName && r.isActive)
        .toList();
  }

  Future<void> loadRoles(String userId) async {
    _isLoadingRoles = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _allRoles = await _firestore.getAllRolesForUser(userId);
      final currentStillValid = _selectedRole != null &&
          rolesForSelectedSector.any((r) => r.roleId == _selectedRole!.roleId);
      if (!currentStillValid) {
        _selectDefaultRoleForSector(_selectedSectorName);
      }
    } catch (e) {
      // Keep built-in preset roles available even if offline.
      _errorMessage = AppValidators.friendlyError(e);
    } finally {
      _isLoadingRoles = false;
      notifyListeners();
    }
  }

  void selectSector(String sectorName) {
    if (_selectedSectorName == sectorName) return;
    _selectedSectorName = sectorName;
    _selectDefaultRoleForSector(sectorName);
    _errorMessage = null;
    notifyListeners();
  }

  void _selectDefaultRoleForSector(String sectorName) {
    final matches = _allRoles
        .where((r) => r.sectorName == sectorName && r.isActive)
        .toList();
    _selectedRole = matches.isNotEmpty ? matches.first : null;
  }

  void selectRole(JobRoleModel role) {
    _selectedRole = role;
    _errorMessage = null;
    notifyListeners();
  }

  void selectDifficulty(String level) {
    _difficultyLevel = level;
    notifyListeners();
  }

  void selectInterviewType(String type) {
    _interviewType = type;
    notifyListeners();
  }

  void selectPresetQuestionCount(int count) {
    _questionCount = count;
    _isCustomQuestionCount = false;
    notifyListeners();
  }

  void enableCustomQuestionCount(int? parsedCount) {
    _isCustomQuestionCount = true;
    if (parsedCount != null &&
        parsedCount >= AppConstants.minCustomQuestions &&
        parsedCount <= AppConstants.maxCustomQuestions) {
      _questionCount = parsedCount;
    }
    notifyListeners();
  }

  Future<JobRoleModel?> addCustomRole({
    required String userId,
    required String roleName,
    String? keywordsInput,
  }) async {
    final trimmed = roleName.trim();
    if (trimmed.isEmpty) return null;

    _isSavingCustomRole = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final parsedKeywords = (keywordsInput ?? '')
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final role = await _firestore.createCustomJobRole(
        userId: userId,
        sectorName: _selectedSectorName,
        roleName: trimmed,
        keywords: parsedKeywords,
      );
      _allRoles = [..._allRoles, role];
      _selectedRole = role;
      return role;
    } catch (e) {
      _errorMessage = AppValidators.friendlyError(e);
      return null;
    } finally {
      _isSavingCustomRole = false;
      notifyListeners();
    }
  }

  /// Clears user-specific custom roles and resets setup state (e.g. on logout).
  void clear() {
    _allRoles = List<JobRoleModel>.from(kPresetJobRoles);
    _selectedSectorName = InterviewSectors.itAndEngineering;
    _selectDefaultRoleForSector(_selectedSectorName);
    _difficultyLevel = DifficultyLevels.medium;
    _interviewType = InterviewTypes.technicalOrDomain;
    _questionCount = 8;
    _isCustomQuestionCount = false;
    _isLoadingRoles = false;
    _isSavingCustomRole = false;
    _errorMessage = null;
    notifyListeners();
  }
}
