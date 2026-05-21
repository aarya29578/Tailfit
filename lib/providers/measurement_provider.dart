// lib/providers/measurement_provider.dart
//
// MongoDB/HTTP-backed measurement provider. Replaces the old Firebase impl.
// Keeps the same public API so screens (history, manual entry, processing,
// results) don't need changes beyond what's already in place.

import 'dart:io';
import 'package:flutter/material.dart';

import '../models/measurement_model.dart';
import '../services/api_service.dart';
import '../services/http_auth_service.dart';
import '../services/http_data_service.dart';
import '../services/pdf_service.dart';
import '../services/scale_service.dart';

class MeasurementProvider with ChangeNotifier {
  final HttpDataService _data = HttpDataService.instance;
  final ApiService     _apiService = ApiService.instance;
  final PdfService     _pdfService = PdfService();

  List<MeasurementModel> _measurements = [];
  MeasurementModel?      _currentMeasurement;
  List<MeasurementModel> _recentMeasurements = [];
  bool _isLoading = false;
  bool _isHistoryLoading = false;
  String? _error;
  double _processingProgress = 0.0;

  List<MeasurementModel> get measurements        => _measurements;
  MeasurementModel?      get currentMeasurement  => _currentMeasurement;
  List<MeasurementModel> get recentMeasurements  => _recentMeasurements;
  bool   get isLoading          => _isLoading;
  bool   get isHistoryLoading   => _isHistoryLoading;
  String? get error             => _error;
  double get processingProgress => _processingProgress;

  // ── Conversion helpers ─────────────────────────────────────────────────────
  MeasurementModel _toModel(SavedMeasurement s) {
    final values = <String, MeasurementValue>{};
    s.measurements.forEach((k, v) {
      if (v is num) {
        values[k] = MeasurementValue(
          value: v.toDouble(),
          unit: s.unit,
          confidence: (s.confidences[k] as num?)?.toDouble(),
        );
      }
    });
    return MeasurementModel(
      id: s.id,
      userId: HttpAuthService.instance.user?.id ?? '',
      gender: '',
      referenceObject: s.source == 'ai' ? 'two_angle' : (s.source == 'ocr' ? 'ocr_scan' : 'manual_entry'),
      measurements: values,
      createdAt: s.createdAt,
      source: _sourceFromString(s.source),
    );
  }

  MeasurementSource _sourceFromString(String s) {
    switch (s) {
      case 'ai': return MeasurementSource.ai;
      case 'ocr': return MeasurementSource.ocr;
      default: return MeasurementSource.manual;
    }
  }

  Map<String, dynamic> _serializeMeasurements(Map<String, MeasurementValue> m) =>
      m.map((k, v) => MapEntry(k, v.value));

  Map<String, dynamic> _serializeConfidences(Map<String, MeasurementValue> m) =>
      m.map((k, v) => MapEntry(k, v.confidence ?? 1.0));

  // ── Load ───────────────────────────────────────────────────────────────────
  Future<void> loadMeasurements(String userId) async {
    _isHistoryLoading = true;
    notifyListeners();
    try {
      final list = await _data.listMeasurements(limit: 100);
      _measurements = list.map(_toModel).toList();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isHistoryLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadRecentMeasurements(String userId) async {
    _isLoading = true;
    notifyListeners();
    try {
      final list = await _data.listMeasurements(limit: 5);
      _recentMeasurements = list.map(_toModel).toList();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── AI measurement (processes image + saves) ──────────────────────────────
  Future<bool> processImageMeasurement({
    required File imageFile,
    required String userId,
    required String referenceObject,
    required String gender,
  }) async {
    _isLoading = true;
    _processingProgress = 0.0;
    _error = null;
    notifyListeners();

    try {
      _processingProgress = 0.3;
      notifyListeners();

      final result = await _apiService.processBodyMeasurement(
        imageFile: imageFile,
        scaleMmPerPixel: ScaleService.instance.mmPerPixel ?? 0.0,
      );

      final Map<String, MeasurementValue> measurements = {};
      (result['measurements'] as Map?)?.forEach((key, value) {
        measurements[key as String] = MeasurementValue.fromJson(value);
      });

      _processingProgress = 0.8;
      notifyListeners();

      // Persist to MongoDB if signed in
      String savedId = '';
      if (HttpAuthService.instance.isAuthenticated) {
        final saved = await _data.saveMeasurement(
          source: 'ai',
          measurements: _serializeMeasurements(measurements),
          confidences: _serializeConfidences(measurements),
          unit: 'cm',
        );
        savedId = saved.id;
      }

      _currentMeasurement = MeasurementModel(
        id: savedId,
        userId: userId,
        gender: gender,
        referenceObject: referenceObject,
        measurements: measurements,
        createdAt: DateTime.now(),
        source: MeasurementSource.ai,
      );

      if (HttpAuthService.instance.isAuthenticated) {
        await loadRecentMeasurements(userId);
      }

      _processingProgress = 1.0;
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Manual / OCR save ─────────────────────────────────────────────────────
  Future<bool> saveManualMeasurement({
    required String userId,
    required String gender,
    required Map<String, MeasurementValue> measurements,
    MeasurementSource source = MeasurementSource.manual,
    String? clientName,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final sourceStr = source == MeasurementSource.ocr ? 'ocr' : 'manual';

      String savedId = '';
      if (HttpAuthService.instance.isAuthenticated) {
        final saved = await _data.saveMeasurement(
          source: sourceStr,
          measurements: _serializeMeasurements(measurements),
          confidences: _serializeConfidences(measurements),
          unit: 'cm',
          notes: clientName,
        );
        savedId = saved.id;
      } else {
        _error = 'Please sign in to save measurements.';
        return false;
      }

      _currentMeasurement = MeasurementModel(
        id: savedId,
        userId: userId,
        gender: gender,
        referenceObject: source == MeasurementSource.ocr ? 'ocr_scan' : 'manual_entry',
        measurements: measurements,
        createdAt: DateTime.now(),
        source: source,
        clientName: clientName,
      );

      await loadRecentMeasurements(userId);
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Manual comparison: store locally on current measurement only ──────────
  Future<bool> addManualComparison(
    String measurementId,
    Map<String, MeasurementValue> manualMeasurements,
  ) async {
    if (_currentMeasurement == null) return false;
    _currentMeasurement = MeasurementModel(
      id: _currentMeasurement!.id,
      userId: _currentMeasurement!.userId,
      gender: _currentMeasurement!.gender,
      referenceObject: _currentMeasurement!.referenceObject,
      measurements: _currentMeasurement!.measurements,
      manualMeasurements: manualMeasurements,
      imageUrl: _currentMeasurement!.imageUrl,
      pdfUrl: _currentMeasurement!.pdfUrl,
      createdAt: _currentMeasurement!.createdAt,
      source: _currentMeasurement!.source,
    );
    notifyListeners();
    return true;
  }

  // ── Delete ─────────────────────────────────────────────────────────────────
  Future<bool> deleteMeasurement(String id) async {
    try {
      await _data.deleteMeasurement(id);
      _measurements.removeWhere((m) => m.id == id);
      _recentMeasurements.removeWhere((m) => m.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // ── PDF (unchanged) ────────────────────────────────────────────────────────
  Future<File?> generatePDF(MeasurementModel measurement, dynamic user) async {
    try {
      return await _pdfService.generateMeasurementPDF(
        measurement: measurement,
        user: user,
      );
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }

  void setCurrentMeasurement(MeasurementModel measurement) {
    _currentMeasurement = measurement;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}

extension MeasurementModelExtension on MeasurementModel {
  MeasurementModel copyWith({String? id}) {
    return MeasurementModel(
      id: id ?? this.id,
      userId: userId,
      gender: gender,
      referenceObject: referenceObject,
      measurements: measurements,
      manualMeasurements: manualMeasurements,
      imageUrl: imageUrl,
      pdfUrl: pdfUrl,
      createdAt: createdAt,
      source: source,
    );
  }
}
