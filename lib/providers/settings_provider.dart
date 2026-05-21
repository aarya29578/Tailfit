// lib/providers/settings_provider.dart
//
// User preferences (units, language, notifications, etc.) backed by:
//   1. Server (MongoDB) when authenticated
//   2. SharedPreferences locally as a cache + fallback for guests

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/http_auth_service.dart';
import '../services/http_data_service.dart';

class SettingsProvider with ChangeNotifier {
  static const _kCache = 'settings.cache';

  UserSettings _settings = const UserSettings();
  bool _loading = false;

  UserSettings get settings => _settings;
  bool get isLoading => _loading;

  String get unit          => _settings.unit;
  String get language      => _settings.language;
  bool   get notifications => _settings.notifications;

  /// Load: prefer server (when signed in), fall back to local cache.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_kCache);
    if (cached != null) {
      try {
        _settings = UserSettings.fromJson(jsonDecode(cached));
        notifyListeners();
      } catch (_) {}
    }

    if (!HttpAuthService.instance.isAuthenticated) return;

    _loading = true;
    notifyListeners();
    try {
      final fresh = await HttpDataService.instance.getSettings();
      _settings = fresh;
      await prefs.setString(_kCache, jsonEncode(fresh.toJson()));
    } catch (_) {
      // Stick with cache if server unreachable.
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> update(UserSettings next) async {
    _settings = next;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kCache, jsonEncode(next.toJson()));

    if (HttpAuthService.instance.isAuthenticated) {
      try {
        await HttpDataService.instance.updateSettings(next);
      } catch (_) {
        // Local cache already updated; server will sync on next load.
      }
    }
  }

  // ── Granular setters ────────────────────────────────────────────────────
  Future<void> setUnit(String u)         => update(_settings.copyWith(unit: u));
  Future<void> setLanguage(String l)     => update(_settings.copyWith(language: l));
  Future<void> setNotifications(bool n)  => update(_settings.copyWith(notifications: n));
  Future<void> setGender(String? g)      => update(_settings.copyWith(gender: g));
  Future<void> setHeightCm(double? h)    => update(_settings.copyWith(heightCm: h));
  Future<void> setName(String? n)        => update(_settings.copyWith(name: n));
}
