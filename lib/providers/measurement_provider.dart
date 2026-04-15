import 'package:flutter/material.dart';
import 'dart:io';
import '../models/measurement_model.dart';
import '../services/firebase_service.dart';
import '../services/api_service.dart';
import '../services/scale_service.dart';
import '../services/pdf_service.dart';

class MeasurementProvider with ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();
  final ApiService _apiService = ApiService.instance;
  final PdfService _pdfService = PdfService();

  List<MeasurementModel> _measurements = [];
  MeasurementModel? _currentMeasurement;
  List<MeasurementModel> _recentMeasurements = [];
  bool _isLoading = false;
  bool _isHistoryLoading = false;
  String? _error;
  double _processingProgress = 0.0;

  List<MeasurementModel> get measurements => _measurements;
  MeasurementModel? get currentMeasurement => _currentMeasurement;
  List<MeasurementModel> get recentMeasurements => _recentMeasurements;
  bool get isLoading => _isLoading;
  bool get isHistoryLoading => _isHistoryLoading;
  String? get error => _error;
  double get processingProgress => _processingProgress;

  Future<void> loadMeasurements(String userId) async {
    _isHistoryLoading = true;
    notifyListeners();
    try {
      _measurements = await _firebaseService.getUserMeasurements(userId);
      _isHistoryLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isHistoryLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadRecentMeasurements(String userId) async {
    _isLoading = true;
    notifyListeners();
    try {
      _recentMeasurements =
          await _firebaseService.getRecentMeasurements(userId);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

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
      // Step 1: Upload image (10%)
      _processingProgress = 0.1;
      notifyListeners();

      String imageUrl =
          await _firebaseService.uploadImage(imageFile, userId, 'measurement');

      // Step 2: Process with AI (60%)
      _processingProgress = 0.3;
      notifyListeners();

      Map<String, dynamic> result = await _apiService.processBodyMeasurement(
        imageFile: imageFile,
        scaleMmPerPixel: ScaleService.instance.mmPerPixel ?? 0.0,
      );

      // Step 3: Parse results
      Map<String, MeasurementValue> measurements = {};
      result['measurements'].forEach((key, value) {
        measurements[key] = MeasurementValue.fromJson(value);
      });

      // Step 4: Save to database (30%)
      _processingProgress = 0.9;
      notifyListeners();

      _currentMeasurement = MeasurementModel(
        id: '',
        userId: userId,
        gender: gender,
        referenceObject: referenceObject,
        measurements: measurements,
        imageUrl: imageUrl,
        createdAt: DateTime.now(),
        source: MeasurementSource.ai,
      );

      String measurementId =
          await _firebaseService.saveMeasurement(_currentMeasurement!);
      _currentMeasurement = _currentMeasurement!.copyWith(id: measurementId);
      // Refresh recent list so Home screen updates immediately
      await loadRecentMeasurements(userId);

      _processingProgress = 1.0;
      _isLoading = false;
      notifyListeners();

      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> saveManualMeasurement({
    required String userId,
    required String gender,
    required Map<String, MeasurementValue> measurements,
    MeasurementSource source = MeasurementSource.manual,
    String? clientName,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      _currentMeasurement = MeasurementModel(
        id: '',
        userId: userId,
        gender: gender,
        referenceObject:
            source == MeasurementSource.ocr ? 'ocr_scan' : 'manual_entry',
        measurements: measurements,
        createdAt: DateTime.now(),
        source: source,
        clientName: clientName,
      );

      String measurementId =
          await _firebaseService.saveMeasurement(_currentMeasurement!);
      _currentMeasurement = _currentMeasurement!.copyWith(id: measurementId);
      // Refresh recent list so Home screen updates immediately
      await loadRecentMeasurements(userId);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> addManualComparison(
    String measurementId,
    Map<String, MeasurementValue> manualMeasurements,
  ) async {
    try {
      MeasurementModel? measurement =
          await _firebaseService.getMeasurement(measurementId);
      if (measurement != null) {
        MeasurementModel updated = MeasurementModel(
          id: measurement.id,
          userId: measurement.userId,
          gender: measurement.gender,
          referenceObject: measurement.referenceObject,
          measurements: measurement.measurements,
          manualMeasurements: manualMeasurements,
          imageUrl: measurement.imageUrl,
          pdfUrl: measurement.pdfUrl,
          createdAt: measurement.createdAt,
          source: measurement.source,
        );

        await _firebaseService.updateMeasurement(updated);
        _currentMeasurement = updated;
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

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

  MeasurementModel copyWith({String? id}) {
    return MeasurementModel(
      id: id ?? _currentMeasurement!.id,
      userId: _currentMeasurement!.userId,
      gender: _currentMeasurement!.gender,
      referenceObject: _currentMeasurement!.referenceObject,
      measurements: _currentMeasurement!.measurements,
      manualMeasurements: _currentMeasurement!.manualMeasurements,
      imageUrl: _currentMeasurement!.imageUrl,
      pdfUrl: _currentMeasurement!.pdfUrl,
      createdAt: _currentMeasurement!.createdAt,
      source: _currentMeasurement!.source,
    );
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
