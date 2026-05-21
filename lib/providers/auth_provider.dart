import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/http_auth_service.dart';

/// MongoDB/HTTP-backed auth provider. Replaces the old Firebase implementation.
class AuthProvider with ChangeNotifier {
  final HttpAuthService _auth = HttpAuthService.instance;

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

  Future<void> _init() async {
    await _auth.load();
    final u = _auth.user;
    if (u != null) {
      _user = _toModel(u);
      notifyListeners();
    }
  }

  UserModel _toModel(AuthUser u) => UserModel(
        uid: u.id,
        email: u.email,
        name: u.name,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

  // ── Sign In ──────────────────────────────────────────────────────────────
  Future<bool> signIn(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final u = await _auth.login(email: email.trim(), password: password);
      _user = _toModel(u);
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Register ─────────────────────────────────────────────────────────────
  Future<bool> register(String email, String password, String name,
      {String? phone}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final u = await _auth.signup(
        email: email.trim(),
        password: password,
        name: name.trim(),
      );
      _user = _toModel(u);
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Forgot Password ──────────────────────────────────────────────────────
  /// Returns the reset token (dev mode). In production this would be emailed.
  /// Throws on failure; caller should catch.
  Future<String?> sendPasswordReset(String email) =>
      _auth.forgotPassword(email.trim());

  Future<void> resetPassword(String token, String newPassword) =>
      _auth.resetPassword(token: token, newPassword: newPassword);

  // ── Sign Out ─────────────────────────────────────────────────────────────
  Future<void> signOut() async {
    await _auth.signOut();
    _user = null;
    notifyListeners();
  }

  // ── Profile (no-op stubs for compatibility with old code) ────────────────
  Future<void> updateProfile(UserModel updatedUser) async {
    _user = updatedUser;
    notifyListeners();
  }

  Future<UserModel?> getUserData() async => _user;

  bool _isProfileLoading = false;
  bool get isProfileLoading => _isProfileLoading;

  Future<void> loadUserProfile() async {
    // No-op: profile data lives on the server and is loaded at login time.
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
