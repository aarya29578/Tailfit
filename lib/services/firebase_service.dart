import 'dart:io';
import '../models/user_model.dart';
import '../models/measurement_model.dart';

/// Lightweight stub FirebaseService to enable local development when Firebase SDK is not
/// available. This provides the same method signatures but stores data locally.
class FirebaseService {
  final Map<String, UserModel> _users = {};
  final Map<String, MeasurementModel> _measurements = {};

  Future<UserModel?> signInWithEmail(String email, String password) async {
    // For local dev, return null (not authenticated)
    return null;
  }

  Future<UserModel?> registerWithEmail(
      String email, String password, String name) async {
    final uid = 'local_${DateTime.now().millisecondsSinceEpoch}';
    final user = UserModel(
        uid: uid,
        email: email,
        name: name,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now());
    _users[uid] = user;
    return user;
  }

  Future<void> signOut() async {}

  Future<UserModel?> getUserProfile(String uid) async {
    return _users[uid];
  }

  Future<void> updateUserProfile(UserModel user) async {
    _users[user.uid] = user;
  }

  Future<String> saveMeasurement(MeasurementModel measurement) async {
    final id = 'm_${DateTime.now().millisecondsSinceEpoch}';
    final copy = measurement.copyWith(id: id);
    _measurements[id] = copy;
    return id;
  }

  Future<void> updateMeasurement(MeasurementModel measurement) async {
    _measurements[measurement.id] = measurement;
  }

  Future<List<MeasurementModel>> getUserMeasurements(String userId) async {
    return _measurements.values.where((m) => m.userId == userId).toList();
  }

  Future<MeasurementModel?> getMeasurement(String measurementId) async {
    return _measurements[measurementId];
  }

  Future<String> uploadImage(File imageFile, String userId, String type) async {
    // For now return the local file path as URL
    return imageFile.path;
  }

  Future<String> uploadPDF(File pdfFile, String userId) async {
    return pdfFile.path;
  }

  Future<void> deleteFile(String fileUrl) async {}

  // Current user stub
  UserModel? get currentUser => null;

  Stream<UserModel?> get authStateChanges async* {
    yield null;
  }
}
