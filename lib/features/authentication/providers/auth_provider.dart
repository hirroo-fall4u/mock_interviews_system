import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../core/utils/validators.dart';
import '../../../models/user_model.dart';
import '../services/auth_service.dart';

/// Reactive authentication and profile state used by GoRouter and UI screens.
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? authService})
      : _authService = authService ?? AuthService() {
    _firebaseUser = _authService.currentUser;
    _authSub = _authService.authStateChanges.listen(_onAuthStateChanged);
    if (_firebaseUser != null) {
      unawaited(reloadProfile());
    } else {
      _initialized = true;
    }
  }

  final AuthService _authService;
  StreamSubscription<User?>? _authSub;

  User? _firebaseUser;
  UserModel? _userProfile;
  bool _initialized = false;
  bool _isLoading = false;
  bool _isAuthFlowInProgress = false;
  String? _errorMessage;
  String? _profileErrorMessage;

  User? get firebaseUser => _firebaseUser;
  UserModel? get userProfile => _userProfile;
  bool get isAuthenticated => _firebaseUser != null;
  bool get isInitialized => _initialized;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get profileErrorMessage => _profileErrorMessage;

  String get displayName {
    final fromProfile = _userProfile?.fullName.trim();
    if (fromProfile != null && fromProfile.isNotEmpty) return fromProfile;
    final fromAuth = _firebaseUser?.displayName?.trim();
    if (fromAuth != null && fromAuth.isNotEmpty) return fromAuth;
    final email = _firebaseUser?.email ?? '';
    return email.contains('@') ? email.split('@').first : 'Candidate';
  }

  Future<void> _onAuthStateChanged(User? user) async {
    // Avoid racing with signUp/login while they create or load the user profile.
    if (_isAuthFlowInProgress) return;

    _firebaseUser = user;
    if (user == null) {
      _userProfile = null;
      _errorMessage = null;
      _profileErrorMessage = null;
      _initialized = true;
      notifyListeners();
      return;
    }

    try {
      _userProfile = await _authService.ensureUserProfile(user);
    } catch (_) {
      // Keep authenticated state even if profile fetch hits a transient error.
    } finally {
      _initialized = true;
      notifyListeners();
    }
  }

  Future<void> reloadProfile() async {
    final user = _firebaseUser;
    if (user == null) {
      _initialized = true;
      notifyListeners();
      return;
    }
    try {
      _userProfile = await _authService.ensureUserProfile(user);
    } catch (_) {
      // Non-fatal; UI has fallback displayName from FirebaseAuth.
    } finally {
      _initialized = true;
      notifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  void clearProfileError() {
    if (_profileErrorMessage != null) {
      _profileErrorMessage = null;
      notifyListeners();
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _isAuthFlowInProgress = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _userProfile = await _authService.signIn(
        email: email,
        password: password,
      );
      _firebaseUser = _authService.currentUser;
      _initialized = true;
      return true;
    } catch (e) {
      _firebaseUser = _authService.currentUser;
      _errorMessage = AppValidators.friendlyError(e);
      return false;
    } finally {
      _isAuthFlowInProgress = false;
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signUp({
    required String fullName,
    required String email,
    String? phone,
    required String password,
  }) async {
    _isLoading = true;
    _isAuthFlowInProgress = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _userProfile = await _authService.signUp(
        fullName: fullName,
        email: email,
        phone: phone,
        password: password,
      );
      _firebaseUser = _authService.currentUser;
      _initialized = true;
      return true;
    } catch (e) {
      _firebaseUser = _authService.currentUser;
      _errorMessage = AppValidators.friendlyError(e);
      return false;
    } finally {
      _isAuthFlowInProgress = false;
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.sendPasswordResetEmail(email);
      return true;
    } catch (e) {
      _errorMessage = AppValidators.friendlyError(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateProfile({
    required String fullName,
    String? phone,
  }) async {
    final user = _firebaseUser;
    if (user == null) {
      _profileErrorMessage = 'You are not signed in. Please log in again.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _profileErrorMessage = null;
    notifyListeners();

    try {
      _userProfile = await _authService.updateProfile(
        userId: user.uid,
        fullName: fullName,
        phone: phone,
      );
      return true;
    } catch (e) {
      _profileErrorMessage = AppValidators.friendlyError(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _isLoading = true;
    _errorMessage = null;
    _profileErrorMessage = null;
    notifyListeners();
    try {
      await _authService.signOut();
      _firebaseUser = null;
      _userProfile = null;
    } catch (e) {
      _errorMessage = AppValidators.friendlyError(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
