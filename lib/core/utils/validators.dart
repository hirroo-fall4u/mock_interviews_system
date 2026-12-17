import 'package:firebase_auth/firebase_auth.dart';

/// Form validation helpers and friendly Firebase error formatting.
abstract final class AppValidators {
  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );
  static final RegExp _phoneRegex = RegExp(r'^[0-9]{10}$');

  static String? validateFullName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter your full name';
    }
    if (trimmed.length < 2) {
      return 'Name must be at least 2 characters';
    }
    if (trimmed.length > 150) {
      return 'Name must be 150 characters or fewer';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter your email address';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  static String? validatePhone(String? value, {bool required = false}) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return required ? 'Please enter your phone number' : null;
    }
    if (!_phoneRegex.hasMatch(raw)) {
      return 'Enter a valid 10-digit phone number (digits only)';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Please enter your password';
    }
    if (raw.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  static String? validateAnswer(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter your answer before submitting';
    }
    if (trimmed.length < 5) {
      return 'Please provide a more complete answer';
    }
    return null;
  }

  static String friendlyError(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Invalid email or password. Please check and try again.';
        case 'invalid-email':
          return 'The email address format is invalid.';
        case 'email-already-in-use':
          return 'An account already exists with this email address.';
        case 'weak-password':
          return 'Password is too weak. Use at least 6 characters.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait a moment and try again.';
        case 'network-request-failed':
          return 'Network error. Please check your internet connection.';
        case 'operation-not-allowed':
          return 'Email/Password sign-in is not enabled in Firebase Authentication yet.';
        default:
          return error.message ?? 'Authentication failed (${error.code}).';
      }
    }
    if (error is FirebaseException) {
      if (error.code == 'permission-denied') {
        return 'Permission denied while accessing Firestore. Please verify you are signed in.';
      }
      if (error.code == 'unavailable') {
        return 'Network unavailable. Please check your connection and retry.';
      }
      return error.message ?? 'Database error (${error.code}).';
    }
    return error.toString().replaceFirst('Exception: ', '');
  }
}
