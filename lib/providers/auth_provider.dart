import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';

class AuthProvider with ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();
  UserModel? _user;
  bool _isLoading = false;
  String? _error;

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _user != null;

  AuthProvider() {
    _init();
  }

  /// Listens to Firebase auth state changes (no Firestore calls here).
  void _init() {
    try {
      _firebaseService.authStateChanges.listen(
        (user) {
          if (!_isLoading) {
            _user = user;
            notifyListeners();
          }
        },
        onError: (e) {
          debugPrint('authStateChanges error: $e');
          notifyListeners();
        },
      );
    } catch (e) {
      // Firebase not configured — app runs in offline/skip-auth mode.
      debugPrint('Firebase unavailable: $e');
    }
  }

  // ── Sign In ──────────────────────────────────────────────────────────────

  Future<bool> signIn(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _user = await _firebaseService.signInWithEmail(email, password);
      _isLoading = false;
      notifyListeners();
      return _user != null;
    } on FirebaseAuthException catch (e) {
      _error = _mapAuthError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e, stack) {
      debugPrint('signIn error: $e\n$stack');
      _error = 'Something went wrong. Please try again.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ── Register ─────────────────────────────────────────────────────────────

  Future<bool> register(
    String email,
    String password,
    String name, {
    String? phone,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Step 1: Firebase Auth (throws FirebaseAuthException on failure)
      _user = await _firebaseService.registerWithEmail(
        email,
        password,
        name,
        phone: phone,
      );

      // Step 2: Firestore write (never fail the user if this fails)
      if (_user != null) {
        try {
          await _firebaseService.saveUserToFirestore(_user!);
        } catch (e) {
          debugPrint('Firestore profile save failed (non-critical): $e');
        }
      }

      _isLoading = false;
      notifyListeners();
      return _user != null;
    } on FirebaseAuthException catch (e) {
      _error = _mapAuthError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e, stack) {
      debugPrint('register error: $e\n$stack');
      // If auth actually created the user, don't block them
      if (_user != null) {
        _isLoading = false;
        notifyListeners();
        return true;
      }
      _error = 'Something went wrong. Please try again.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ── Sign Out ─────────────────────────────────────────────────────────────

  Future<void> signOut() async {
    await _firebaseService.signOut();
    _user = null;
    notifyListeners();
  }

  // ── Profile ──────────────────────────────────────────────────────────────

  Future<void> updateProfile(UserModel updatedUser) async {
    try {
      await _firebaseService.updateUserProfile(updatedUser);
      _user = updatedUser;
      notifyListeners();
    } on Exception catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<UserModel?> getUserData() =>
      _firebaseService.getUserProfile(_user?.uid ?? '');

  bool _isProfileLoading = false;
  bool get isProfileLoading => _isProfileLoading;

  Future<void> loadUserProfile() async {
    if (_user == null) return;
    _isProfileLoading = true;
    notifyListeners();
    try {
      final profile = await _firebaseService.getUserProfile(_user!.uid);
      if (profile != null) _user = profile;
    } catch (e) {
      debugPrint('loadUserProfile error: $e');
    }
    _isProfileLoading = false;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  // ── Error Mapping ────────────────────────────────────────────────────────

  static String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'invalid-credential':
        return 'Invalid email or password.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'user-disabled':
        return 'This account has been disabled. Contact support.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'Network error. Check your internet connection.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}
