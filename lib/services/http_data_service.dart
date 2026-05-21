// lib/services/http_data_service.dart
//
// Single HTTP service for user data (measurements + settings) — calls FastAPI
// backend on the server. All endpoints are JWT-protected via HttpAuthService.

import 'dart:convert';
import 'package:http/http.dart' as http;

import 'api_service.dart';
import 'http_auth_service.dart';

class SavedMeasurement {
  final String id;
  final String source;          // manual | ai | ocr
  final Map<String, dynamic> measurements;
  final Map<String, dynamic> confidences;
  final double? heightCm;
  final String unit;
  final String? notes;
  final DateTime createdAt;

  SavedMeasurement({
    required this.id,
    required this.source,
    required this.measurements,
    required this.confidences,
    required this.heightCm,
    required this.unit,
    required this.notes,
    required this.createdAt,
  });

  factory SavedMeasurement.fromJson(Map<String, dynamic> j) => SavedMeasurement(
        id: j['id'] as String,
        source: j['source'] as String? ?? 'manual',
        measurements: Map<String, dynamic>.from(j['measurements'] ?? {}),
        confidences:  Map<String, dynamic>.from(j['confidences']  ?? {}),
        heightCm: (j['height_cm'] as num?)?.toDouble(),
        unit: j['unit'] as String? ?? 'cm',
        notes: j['notes'] as String?,
        createdAt: DateTime.tryParse(j['created_at'] ?? '') ?? DateTime.now(),
      );
}

class UserSettings {
  final String unit;            // cm | inches
  final String language;        // en | hi | es ...
  final bool notifications;
  final String? gender;
  final double? heightCm;
  final String? name;

  const UserSettings({
    this.unit = 'cm',
    this.language = 'en',
    this.notifications = true,
    this.gender,
    this.heightCm,
    this.name,
  });

  UserSettings copyWith({
    String? unit, String? language, bool? notifications,
    String? gender, double? heightCm, String? name,
  }) =>
      UserSettings(
        unit: unit ?? this.unit,
        language: language ?? this.language,
        notifications: notifications ?? this.notifications,
        gender: gender ?? this.gender,
        heightCm: heightCm ?? this.heightCm,
        name: name ?? this.name,
      );

  Map<String, dynamic> toJson() => {
        'unit': unit,
        'language': language,
        'notifications': notifications,
        'gender': gender,
        'height_cm': heightCm,
        'name': name,
      };

  factory UserSettings.fromJson(Map<String, dynamic> j) => UserSettings(
        unit: j['unit'] ?? 'cm',
        language: j['language'] ?? 'en',
        notifications: j['notifications'] ?? true,
        gender: j['gender'],
        heightCm: (j['height_cm'] as num?)?.toDouble(),
        name: j['name'],
      );
}

class HttpDataService {
  HttpDataService._();
  static final HttpDataService instance = HttpDataService._();

  Map<String, String> get _authHeaders {
    final t = HttpAuthService.instance.token;
    if (t == null) throw StateError('Not signed in');
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $t',
    };
  }

  Uri _url(String path) => Uri.parse('${ApiService.baseUrl}$path');

  // ── Measurements ──────────────────────────────────────────────────────────
  Future<SavedMeasurement> saveMeasurement({
    required String source,                     // manual | ai | ocr
    required Map<String, dynamic> measurements,
    Map<String, dynamic> confidences = const {},
    double? heightCm,
    String unit = 'cm',
    String? notes,
  }) async {
    final res = await http.post(
      _url('/api/v1/measurements'),
      headers: _authHeaders,
      body: jsonEncode({
        'source': source,
        'measurements': measurements,
        'confidences': confidences,
        'height_cm': heightCm,
        'unit': unit,
        'notes': notes,
      }),
    ).timeout(const Duration(seconds: 30));

    if (res.statusCode == 200) {
      return SavedMeasurement.fromJson(jsonDecode(res.body));
    }
    throw _err(res, 'Could not save measurement');
  }

  Future<List<SavedMeasurement>> listMeasurements({int limit = 50}) async {
    final res = await http.get(
      _url('/api/v1/measurements?limit=$limit'),
      headers: _authHeaders,
    ).timeout(const Duration(seconds: 30));

    if (res.statusCode == 200) {
      final List data = jsonDecode(res.body);
      return data.map((e) => SavedMeasurement.fromJson(e)).toList();
    }
    throw _err(res, 'Could not load history');
  }

  Future<void> deleteMeasurement(String id) async {
    final res = await http.delete(
      _url('/api/v1/measurements/$id'),
      headers: _authHeaders,
    ).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw _err(res, 'Could not delete');
  }

  // ── Settings ──────────────────────────────────────────────────────────────
  Future<UserSettings> getSettings() async {
    final res = await http.get(
      _url('/api/v1/settings'),
      headers: _authHeaders,
    ).timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      return UserSettings.fromJson(jsonDecode(res.body));
    }
    throw _err(res, 'Could not load settings');
  }

  Future<UserSettings> updateSettings(UserSettings s) async {
    final res = await http.put(
      _url('/api/v1/settings'),
      headers: _authHeaders,
      body: jsonEncode(s.toJson()),
    ).timeout(const Duration(seconds: 15));
    if (res.statusCode == 200) {
      return UserSettings.fromJson(jsonDecode(res.body));
    }
    throw _err(res, 'Could not save settings');
  }

  String _err(http.Response res, String fallback) {
    try {
      final d = jsonDecode(res.body);
      if (d is Map && d['detail'] != null) return d['detail'].toString();
    } catch (_) {}
    return '$fallback (HTTP ${res.statusCode})';
  }
}
