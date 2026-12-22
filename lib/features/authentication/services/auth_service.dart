import 'package:firebase_auth/firebase_auth.dart';

import '../../../models/user_model.dart';
import '../../../services/firestore_service.dart';

/// Authentication service backed by Firebase Authentication and Firestore `users`.
class AuthService {
  AuthService({
    FirebaseAuth? auth,
    FirestoreService? firestoreService,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestoreService ?? FirestoreService();

  final FirebaseAuth _auth;
  final FirestoreService _firestore;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  /// Signs in with email & password and ensures a `users` profile document exists.
  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Sign-in succeeded but no user profile was returned.',
      );
    }
    return ensureUserProfile(user);
  }

  /// Registers a Firebase Auth account and creates the Firestore `users` profile.
  Future<UserModel> signUp({
    required String fullName,
    required String email,
    String? phone,
    required String password,
  }) async {
    final trimmedName = fullName.trim();
    final trimmedEmail = email.trim();
    final trimmedPhone = phone?.trim();

    final credential = await _auth.createUserWithEmailAndPassword(
      email: trimmedEmail,
      password: password,
    );
    final firebaseUser = credential.user;
    if (firebaseUser == null) {
      throw FirebaseAuthException(
        code: 'user-creation-failed',
        message: 'Account creation succeeded but no user profile was returned.',
      );
    }
    await firebaseUser.updateDisplayName(trimmedName);

    final createdAt = firebaseUser.metadata.creationTime ?? DateTime.now();
    final profile = UserModel(
      userId: firebaseUser.uid,
      fullName: trimmedName,
      email: trimmedEmail,
      phone: (trimmedPhone == null || trimmedPhone.isEmpty)
          ? null
          : trimmedPhone,
      createdAt: createdAt,
    );

    final existing = await _firestore.getUser(firebaseUser.uid);
    if (existing == null) {
      await _firestore.upsertUser(profile);
      return profile;
    }

    await _firestore.updateUserProfile(
      userId: firebaseUser.uid,
      fullName: trimmedName,
      phone: profile.phone,
    );
    return existing.copyWith(
      fullName: trimmedName,
      phone: profile.phone,
    );
  }

  Future<void> sendPasswordResetEmail(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<UserModel> ensureUserProfile(User firebaseUser) async {
    final existing = await _firestore.getUser(firebaseUser.uid);
    if (existing != null) return existing;

    final fallbackName = (firebaseUser.displayName?.trim().isNotEmpty ?? false)
        ? firebaseUser.displayName!.trim()
        : (firebaseUser.email?.split('@').first ?? 'Candidate');
    final profile = UserModel(
      userId: firebaseUser.uid,
      fullName: fallbackName,
      email: firebaseUser.email ?? '',
      phone: firebaseUser.phoneNumber,
      createdAt: firebaseUser.metadata.creationTime ?? DateTime.now(),
    );
    await _firestore.upsertUser(profile);
    return profile;
  }

  Future<UserModel> updateProfile({
    required String userId,
    required String fullName,
    String? phone,
  }) async {
    final trimmedName = fullName.trim();
    final trimmedPhone = phone?.trim();
    final normalizedPhone =
        (trimmedPhone == null || trimmedPhone.isEmpty) ? null : trimmedPhone;

    final existing = await _firestore.getUser(userId);
    if (existing == null) {
      final current = _auth.currentUser;
      final created = UserModel(
        userId: userId,
        fullName: trimmedName,
        email: current?.email ?? '',
        phone: normalizedPhone,
        createdAt: current?.metadata.creationTime ?? DateTime.now(),
      );
      await _firestore.upsertUser(created);
      await current?.updateDisplayName(trimmedName);
      return created;
    }

    await _firestore.updateUserProfile(
      userId: userId,
      fullName: trimmedName,
      phone: normalizedPhone,
    );
    await _auth.currentUser?.updateDisplayName(trimmedName);
    return existing.copyWith(
      fullName: trimmedName,
      phone: normalizedPhone,
    );
  }

  Future<void> signOut() => _auth.signOut();
}
