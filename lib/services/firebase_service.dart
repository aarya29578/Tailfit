import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/user_model.dart';
import '../models/measurement_model.dart';

class FirebaseService {
  // Lazy getters — only accessed when Firebase is actually initialized.
  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  FirebaseStorage get _storage => FirebaseStorage.instance;

  // ── Auth ──────────────────────────────────────────────────────────────────

  Future<UserModel?> signInWithEmail(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(
        email: email, password: password);
    if (cred.user == null) return null;
    // Try to load full Firestore profile; fall back to auth token info
    final profile = await getUserProfile(cred.user!.uid);
    if (profile != null) return profile;
    return UserModel(
      uid: cred.user!.uid,
      email: cred.user!.email ?? email,
      name: cred.user!.displayName ?? '',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  Future<UserModel?> registerWithEmail(
      String email, String password, String name,
      {String? phone}) async {
    final cred = await _auth.createUserWithEmailAndPassword(
        email: email, password: password);
    if (cred.user == null) return null;
    final now = DateTime.now();
    return UserModel(
      uid: cred.user!.uid,
      email: email,
      name: name,
      phoneNumber: phone,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Saves user profile to Firestore. Call this separately after [registerWithEmail].
  Future<void> saveUserToFirestore(UserModel user) async {
    await _db.collection('users').doc(user.uid).set(user.toJson());
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  UserModel? get currentUser {
    final u = _auth.currentUser;
    if (u == null) return null;
    return UserModel(
      uid: u.uid,
      email: u.email ?? '',
      name: u.displayName ?? '',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  /// Auth-state changes stream.
  /// Returns a minimal UserModel from the Auth token only — no Firestore call.
  /// Use [getUserProfile] explicitly whenever you need the full profile.
  Stream<UserModel?> get authStateChanges {
    return _auth.authStateChanges().map((u) {
      if (u == null) return null;
      return UserModel(
        uid: u.uid,
        email: u.email ?? '',
        name: u.displayName ?? '',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    });
  }

  // ── User profile ──────────────────────────────────────────────────────────

  Future<UserModel?> getUserProfile(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    final data = Map<String, dynamic>.from(doc.data()!);
    // Convert Firestore Timestamps → ISO strings for UserModel.fromJson
    for (final key in ['createdAt', 'updatedAt']) {
      if (data[key] is Timestamp) {
        data[key] = (data[key] as Timestamp).toDate().toIso8601String();
      }
      data[key] ??= DateTime.now().toIso8601String();
    }
    return UserModel.fromJson({'uid': doc.id, ...data});
  }

  Future<void> updateUserProfile(UserModel user) async {
    await _db.collection('users').doc(user.uid).update(user.toJson());
  }

  // ── Measurements ──────────────────────────────────────────────────────────

  Future<String> saveMeasurement(MeasurementModel measurement) async {
    final data = measurement.toJson();
    // Store both field names so the document is queryable regardless of
    // which field name was used in existing documents.
    data['uid'] = measurement.userId;
    // Use Firestore server timestamp for correct ordering
    data['createdAt'] = FieldValue.serverTimestamp();
    final ref = await _db.collection('measurements').add(data);
    debugPrint(
        '[Firestore] saved measurement ${ref.id} for uid=${measurement.userId}, clientName=${measurement.clientName}');
    return ref.id;
  }

  Future<void> updateMeasurement(MeasurementModel measurement) async {
    await _db
        .collection('measurements')
        .doc(measurement.id)
        .update(measurement.toJson());
  }

  Future<MeasurementModel?> getMeasurement(String measurementId) async {
    final doc = await _db.collection('measurements').doc(measurementId).get();
    if (!doc.exists || doc.data() == null) return null;
    return _docToModel(doc);
  }

  Future<List<MeasurementModel>> getUserMeasurements(String userId) async {
    // Query by both 'uid' (legacy flat docs) and 'userId' (app-saved docs).
    // Avoids composite index requirement by omitting orderBy — sorted client-side.
    final results = <MeasurementModel>[];
    final seen = <String>{};
    for (final field in ['uid', 'userId']) {
      try {
        final snap = await _db
            .collection('measurements')
            .where(field, isEqualTo: userId)
            .get();
        debugPrint('[Firestore] $field query → ${snap.docs.length} docs');
        for (final doc in snap.docs) {
          if (seen.add(doc.id)) {
            try {
              results.add(_docToModel(doc));
            } catch (e) {
              debugPrint('[Firestore] _docToModel error on ${doc.id}: $e');
            }
          }
        }
      } catch (e) {
        debugPrint('[Firestore] query by $field error: $e');
      }
    }
    results.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return results;
  }

  Future<List<MeasurementModel>> getRecentMeasurements(String userId) async {
    final all = await getUserMeasurements(userId);
    return all.take(5).toList();
  }

  MeasurementModel _docToModel(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = Map<String, dynamic>.from(doc.data()!);
    data['id'] = doc.id;

    // ── Normalise uid / userId field ──────────────────────────────────────
    // Legacy flat docs use 'uid'; app-saved docs use 'userId'.
    data['userId'] =
        (data['userId'] as String?) ?? (data['uid'] as String?) ?? '';

    // ── createdAt → ISO String ─────────────────────────────────────────────
    if (data['createdAt'] is Timestamp) {
      data['createdAt'] =
          (data['createdAt'] as Timestamp).toDate().toIso8601String();
    }
    data['createdAt'] ??= DateTime.now().toIso8601String();

    // ── Parse measurements ────────────────────────────────────────────────
    // Format A – nested: measurements: { chest: { value, unit } }
    // Format B – flat:   shoulder: 45, sleeve: 60, neck: 38 ...
    Map<String, MeasurementValue> measurements = {};
    if (data['measurements'] is Map) {
      final raw = data['measurements'] as Map;
      raw.forEach((key, value) {
        try {
          if (value is Map) {
            measurements[key.toString()] =
                MeasurementValue.fromJson(Map<String, dynamic>.from(value));
          } else if (value is num) {
            measurements[key.toString()] =
                MeasurementValue(value: value.toDouble(), unit: 'cm');
          }
        } catch (_) {}
      });
    } else {
      // Flat document: read well-known top-level number fields directly.
      const flatFields = [
        'shoulder',
        'sleeve',
        'neck',
        'inseam',
        'armLength',
        'arm_length',
        'chest',
        'waist',
        'hips',
        'bust',
        'shoulder_width',
        'leg_length',
        'leg_waist',
        'seat',
        'thigh',
        'knee',
        'bottom',
        'inside_leg',
      ];
      for (final field in flatFields) {
        final v = data[field];
        if (v == null) continue;
        final num? val = v is num ? v : double.tryParse(v.toString());
        if (val == null) continue;
        // Normalise 'armLength' → 'arm_length' for consistency
        final key = field == 'armLength' ? 'arm_length' : field;
        measurements[key] = MeasurementValue(value: val.toDouble(), unit: 'cm');
      }
    }

    // ── source ────────────────────────────────────────────────────────────
    MeasurementSource source;
    final sourceStr = data['source'] as String? ?? 'manual';
    try {
      source = MeasurementSource.values.firstWhere(
        (e) => e.toString() == 'MeasurementSource.$sourceStr',
      );
    } catch (_) {
      source = MeasurementSource.manual;
    }

    final clientName = data['clientName'] as String?;
    debugPrint(
        '[Firestore] _docToModel ${data['id']}: source=$sourceStr, clientName=$clientName');
    return MeasurementModel(
      id: data['id'] as String,
      userId: data['userId'] as String,
      gender: data['gender'] as String? ?? 'unspecified',
      referenceObject: data['referenceObject'] as String? ?? 'manual_entry',
      measurements: measurements,
      manualMeasurements: null,
      imageUrl: data['imageUrl'] as String?,
      pdfUrl: data['pdfUrl'] as String?,
      createdAt: DateTime.parse(data['createdAt'] as String),
      source: source,
      clientName: clientName,
    );
  }

  // ── Storage ───────────────────────────────────────────────────────────────

  Future<String> uploadImage(File imageFile, String userId, String type) async {
    final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
    final ref = _storage.ref().child('users/$userId/$type/$fileName');
    final task = await ref.putFile(imageFile);
    return await task.ref.getDownloadURL();
  }

  Future<String> uploadPDF(File pdfFile, String userId) async {
    final fileName = '${DateTime.now().millisecondsSinceEpoch}.pdf';
    final ref = _storage.ref().child('users/$userId/pdfs/$fileName');
    final task = await ref.putFile(pdfFile);
    return await task.ref.getDownloadURL();
  }

  Future<void> deleteFile(String fileUrl) async {
    try {
      final ref = _storage.refFromURL(fileUrl);
      await ref.delete();
    } catch (_) {}
  }
}
