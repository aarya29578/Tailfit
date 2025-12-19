// lib/services/api_service.dart

import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

class ApiService {
  static const _ANDROID = 'http://192.168.0.100:8000';
  static const _IOS = 'http://127.0.0.1:8000';

  static String? _overrideBaseUrl;

  ApiService._private();
  static final ApiService instance = ApiService._private();

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _overrideBaseUrl = prefs.getString('api_base_url');
  }

  static String get baseUrl {
    if (_overrideBaseUrl != null && _overrideBaseUrl!.isNotEmpty) {
      return _overrideBaseUrl!;
    }
    if (Platform.isAndroid) return _ANDROID;
    if (Platform.isIOS) return _IOS;
    return _ANDROID;
  }

  static Future<void> setBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('api_base_url', url);
    _overrideBaseUrl = url;
  }

  // --------------------------------------------------------------
  // SINGLE FILE MULTIPART
  // --------------------------------------------------------------
  static Future<dynamic> _multipartUpload(
      String endpoint, File image, Map<String, String> fields,
      {String fileFieldName = "image"}) async {
    final uri = Uri.parse("$baseUrl$endpoint");

    final req = http.MultipartRequest("POST", uri);

    req.files.add(
      await http.MultipartFile.fromPath(fileFieldName, image.path),
    );

    req.fields.addAll(fields);

    final res = await req.send();
    final body = await res.stream.bytesToString();

    try {
      return jsonDecode(body);
    } catch (e) {
      return {"status": "error", "raw": body};
    }
  }

  // --------------------------------------------------------------
  // MULTIPLE FILE MULTIPART
  // --------------------------------------------------------------
  static Future<dynamic> _multipartUploadMultiple(
      String endpoint,
      Map<String, File> files,
      Map<String, String> fields) async {

    final uri = Uri.parse("$baseUrl$endpoint");
    final req = http.MultipartRequest("POST", uri);

    for (final entry in files.entries) {
      req.files.add(await http.MultipartFile.fromPath(
        entry.key, entry.value.path));
    }

    req.fields.addAll(fields);

    final res = await req.send();
    final body = await res.stream.bytesToString();

    try {
      return jsonDecode(body);
    } catch (e) {
      return {"status": "error", "raw": body};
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
    return _multipartUpload("/validate/pose", img, {});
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
    final files = {
      "front": front,
      "side": side,
    };

    final fields = {
      "height": height.toString(),
      "height_unit": heightUnit,
      "userId": "mobile-user",
      "timestamp": DateTime.now().toIso8601String(),
    };

    return _multipartUploadMultiple(
        "/measure_two/upload_two", files, fields);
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
