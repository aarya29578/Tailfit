// lib/services/pose_service.dart
//
// Thin wrapper around Google ML Kit PoseDetector.
// Image-to-InputImage conversion lives in guided_camera_screen.dart,
// which has access to the CameraController for rotation data.

import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

class PoseService {
  final PoseDetector _detector = PoseDetector(
    options: PoseDetectorOptions(
      mode: PoseDetectionMode.stream,
      model: PoseDetectionModel.base,
    ),
  );

  /// Run detection on a pre-built [InputImage] and return the pose list.
  Future<List<Pose>> detect(InputImage inputImage) async {
    try {
      final poses = await _detector.processImage(inputImage);
      if (poses.isNotEmpty) {
        debugPrint(
            '[PoseService] POSE DETECTED — ${poses.first.landmarks.length} landmarks');
      } else {
        debugPrint('[PoseService] No body detected in frame');
      }
      return poses;
    } catch (e) {
      debugPrint('[PoseService] detection error: $e');
      return [];
    }
  }

  void dispose() => _detector.close();
}
