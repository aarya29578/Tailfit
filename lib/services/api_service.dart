// lib/services/api_service.dart

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

/// Priority order for base URL resolution:
///   1. DEPLOYED_URL  — permanent cloud URL (set this once when deployed)
///   2. Runtime override saved in SharedPreferences (from Settings screen)
///   3. Platform fallback (localhost for desktop, LAN for mobile — dev only)
class ApiService {
  // ── 1. Set your deployed backend URL here once and forget about IPs ──────
  //    Leave as empty string while still in local dev.
  static const _deployedUrl = 'http://147.93.27.118:8000';  // production server

  // ── 2. Local dev fallbacks (only used when _deployedUrl is empty) ─────────
  static const _localDesktop = 'http://127.0.0.1:8000';
  static const _localMobile  = 'http://127.0.0.1:8000';

  // ── Request timeouts ──────────────────────────────────────────────────────
  static const _uploadTimeout  = Duration(seconds: 120);

  static String? _overrideBaseUrl;

  ApiService._private();
  static final ApiService instance = ApiService._private();

  /// Call once in main() before runApp().
  static Future<void> init() async {
    // Deployed URL always wins — no prefs needed.
    if (_deployedUrl.isNotEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    String? saved = prefs.getString('api_base_url');
    if (saved != null && saved.isNotEmpty) {
      // Strip accidental /api/v1 suffix
      saved = saved.replaceAll(RegExp(r'/api/v1/?$'), '');
      await prefs.setString('api_base_url', saved);
    }
    _overrideBaseUrl = saved;
  }

  static String get baseUrl {
    if (_deployedUrl.isNotEmpty) return _deployedUrl;
    if (_overrideBaseUrl != null && _overrideBaseUrl!.isNotEmpty) {
      return _overrideBaseUrl!;
    }
    if (Platform.isAndroid || Platform.isIOS) return _localMobile;
    return _localDesktop;
  }

  /// Persist a custom URL (e.g. ngrok tunnel) at runtime via Settings screen.
  static Future<void> setBaseUrl(String url) async {
    final cleaned = url.replaceAll(RegExp(r'/api/v1/?$'), '').trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('api_base_url', cleaned);
    _overrideBaseUrl = cleaned;
  }

  static Future<void> clearBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('api_base_url');
    _overrideBaseUrl = null;
  }

  // ── Internal helpers ──────────────────────────────────────────────────────

  static void debugLog(String msg) {
    // ignore: avoid_print
    print('[ApiService] $msg');
  }

  static Map<String, dynamic> _errorBody(String message, [Object? err]) {
    debugLog('ERROR: $message ${err ?? ""}');
    return {
      'status': 'error',
      'message': message,
      'detail': err?.toString() ?? '',
    };
  }

  static Future<http.StreamedResponse> _sendWithTimeout(
      http.BaseRequest req, Duration timeout) async {
    debugLog('→ ${req.method} ${req.url}');
    try {
      final res = await req.send().timeout(timeout);
      debugLog('← ${res.statusCode} ${req.url}');
      return res;
    } on TimeoutException {
      debugLog('TIMEOUT after ${timeout.inSeconds}s → ${req.url}');
      throw ApiException('Request timed out after ${timeout.inSeconds}s');
    } on SocketException catch (e) {
      debugLog('SOCKET ERROR → ${req.url}: ${e.message}');
      throw ApiException(
          'Cannot reach backend at $baseUrl — run: adb reverse tcp:8000 tcp:8000 (${e.message})');
    }
  }

  // --------------------------------------------------------------
  // SINGLE FILE MULTIPART
  // --------------------------------------------------------------
  static Future<dynamic> _multipartUpload(
      String endpoint, File image, Map<String, String> fields,
      {String fileFieldName = 'image'}) async {
    final uri = Uri.parse('$baseUrl$endpoint');
    final req = http.MultipartRequest('POST', uri);
    req.files.add(await http.MultipartFile.fromPath(fileFieldName, image.path));
    req.fields.addAll(fields);

    try {
      final res = await _sendWithTimeout(req, _uploadTimeout);
      final body = await res.stream.bytesToString();
      return _parseBody(body, res.statusCode);
    } on ApiException {
      rethrow;
    } catch (e) {
      return _errorBody('Upload failed', e);
    }
  }

  // --------------------------------------------------------------
  // MULTIPLE FILE MULTIPART
  // --------------------------------------------------------------
  static Future<dynamic> _multipartUploadMultiple(String endpoint,
      Map<String, File> files, Map<String, String> fields) async {
    final uri = Uri.parse('$baseUrl$endpoint');
    final req = http.MultipartRequest('POST', uri);
    for (final entry in files.entries) {
      req.files
          .add(await http.MultipartFile.fromPath(entry.key, entry.value.path));
    }
    req.fields.addAll(fields);

    try {
      final res = await _sendWithTimeout(req, _uploadTimeout);
      final body = await res.stream.bytesToString();
      return _parseBody(body, res.statusCode);
    } on ApiException {
      rethrow;
    } catch (e) {
      return _errorBody('Upload failed', e);
    }
  }

  static dynamic _parseBody(String body, int statusCode) {
    try {
      final decoded = jsonDecode(body);
      if (statusCode >= 400) {
        return _errorBody(
            'Server returned $statusCode', decoded['detail'] ?? body);
      }
      return decoded;
    } catch (_) {
      return _errorBody('Invalid response from server', body);
    }
  }

  // --------------------------------------------------------------
  // REFERENCE CARD / A4 UPLOAD
  // --------------------------------------------------------------
  static Future uploadReferenceImage(File img,
      {required String referenceType}) async {
    return _multipartUpload("/measure/reference", img, {
      "referenceType": referenceType,
    });
  }

  // --------------------------------------------------------------
  // SINGLE IMAGE (OLD FLOW)
  // --------------------------------------------------------------
  static Future uploadBodyImage(File img, double scale) async {
    return _multipartUpload("/measure", img, {
      "scale_mm_per_pixel": scale.toString(),
      "userId": "mobile-user",
      "deviceInfo": Platform.operatingSystem,
      "timestamp": DateTime.now().toIso8601String(),
    });
  }

  // --------------------------------------------------------------
  // POSE VALIDATION
  // --------------------------------------------------------------
  static Future validatePose(File img) async {
    return _multipartUpload("/api/v1/validate/front", img, {});
  }

  // --------------------------------------------------------------
  // THREE ANGLES FLOW
  // --------------------------------------------------------------
  static Future uploadThreeAngles(
      File front, File side, File back, double scale) async {
    final files = {
      "front": front,
      "side": side,
      "back": back,
    };

    final fields = {
      "scale_mm_per_pixel": scale.toString(),
      "userId": "mobile-user",
      "timestamp": DateTime.now().toIso8601String(),
    };

    return _multipartUploadMultiple(
        "/measure_three/upload_three", files, fields);
  }

  // --------------------------------------------------------------
  // TWO ANGLES FLOW (NEW FEATURE)
  // --------------------------------------------------------------
  static Future uploadTwoAngles({
    required File front,
    required File side,
    required double height,
    required String heightUnit,
  }) async {
    // Compress to max 1080px — phone captures are 8-12MP and slow the backend.
    final compFront = await _compressImage(front);
    final compSide  = await _compressImage(side);

    final files = {
      "front": compFront,
      "side":  compSide,
    };

    final fields = {
      "height":      height.toString(),
      "height_unit": heightUnit,
    };

    return _multipartUploadMultiple("/api/v1/measure/two", files, fields);
  }

  /// Resizes image to max 1080px on longest side and re-encodes at 85% quality.
  /// Falls back to original file if compression fails.
  static Future<File> _compressImage(File file) async {
    try {
      final dir    = await getTemporaryDirectory();
      final target = p.join(dir.path, 'comp_${p.basename(file.path)}');
      final result = await FlutterImageCompress.compressAndGetFile(
        file.absolute.path,
        target,
        minWidth:  1080,
        minHeight: 1080,
        quality:   85,
      );
      return result != null ? File(result.path) : file;
    } catch (_) {
      return file;
    }
  }

  // --------------------------------------------------------------
  // SINGLE WRAPPER USED IN PROCESSING SCREEN
  // --------------------------------------------------------------
  Future processBodyMeasurement({
    required File imageFile,
    required double scaleMmPerPixel,
  }) async {
    return ApiService.uploadBodyImage(imageFile, scaleMmPerPixel);
  }
}

/// Thrown for network-level failures (timeout, refused, no route).
class ApiException implements Exception {
  final String message;
  const ApiException(this.message);
  @override
  String toString() => 'ApiException: $message';
}
