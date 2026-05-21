// lib/services/http_auth_service.dart
//
// HTTP-based authentication backed by the FastAPI/MongoDB server.
// Stores JWT token in SharedPreferences for persistence across app launches.

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'api_service.dart';

class AuthUser {
  final String id;
  final String email;
  final String name;
  const AuthUser({required this.id, required this.email, required this.name});

  Map<String, dynamic> toJson() => {'id': id, 'email': email, 'name': name};
  factory AuthUser.fromJson(Map<String, dynamic> j) => AuthUser(
        id: j['id'] ?? j['user_id'] ?? '',
        email: j['email'] ?? '',
        name: j['name'] ?? '',
      );
}

class HttpAuthService {
  static const _kToken = 'auth.jwt_token';
  static const _kUser  = 'auth.user';

  HttpAuthService._();
  static final HttpAuthService instance = HttpAuthService._();

  String? _token;
  AuthUser? _user;

  String? get token => _token;
  AuthUser? get user => _user;
  bool get isAuthenticated => _token != null && _user != null;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_kToken);
    final raw = prefs.getString(_kUser);
    if (raw != null) {
      try { _user = AuthUser.fromJson(jsonDecode(raw)); } catch (_) {}
    }
  }

  Future<void> _save(String token, AuthUser user) async {
    _token = token;
    _user  = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kToken, token);
    await prefs.setString(_kUser, jsonEncode(user.toJson()));
  }

  Future<void> signOut() async {
    _token = null;
    _user  = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
    await prefs.remove(_kUser);
  }

  Uri _url(String path) => Uri.parse('${ApiService.baseUrl}$path');

  Future<AuthUser> signup({required String email, required String password, required String name}) async {
    final res = await http.post(
      _url('/api/v1/auth/signup'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password, 'name': name}),
    ).timeout(const Duration(seconds: 30));

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final user = AuthUser.fromJson(data);
      await _save(data['token'] as String, user);
      return user;
    }
    throw _readError(res, 'Signup failed');
  }

  Future<AuthUser> login({required String email, required String password}) async {
    final res = await http.post(
      _url('/api/v1/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    ).timeout(const Duration(seconds: 30));

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final user = AuthUser.fromJson(data);
      await _save(data['token'] as String, user);
      return user;
    }
    throw _readError(res, 'Login failed');
  }

  /// Returns a reset token (dev mode). In production this token is emailed instead.
  Future<String?> forgotPassword(String email) async {
    final res = await http.post(
      _url('/api/v1/auth/forgot-password'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email}),
    ).timeout(const Duration(seconds: 30));

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      return data['reset_token'] as String?;
    }
    throw _readError(res, 'Could not start password reset');
  }

  Future<void> resetPassword({required String token, required String newPassword}) async {
    final res = await http.post(
      _url('/api/v1/auth/reset-password'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'token': token, 'new_password': newPassword}),
    ).timeout(const Duration(seconds: 30));

    if (res.statusCode != 200) {
      throw _readError(res, 'Password reset failed');
    }
  }

  String _readError(http.Response res, String fallback) {
    try {
      final d = jsonDecode(res.body);
      if (d is Map && d['detail'] != null) return d['detail'].toString();
    } catch (_) {}
    return '$fallback (HTTP ${res.statusCode})';
  }
}
