// lib/widgets/overlay_painter.dart
//
// CustomPainter that draws:
//   1. A white dashed body-shaped guide (always visible)
//   2. The live ML Kit skeleton (green = aligned, red = not)
//
// Coordinate translation follows the official google_mlkit_flutter example:
//   • rotate 90/270 → swap the dimension used for scaling
//   • front camera → mirror X axis

import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

// ─── Skeleton bone pairs ──────────────────────────────────────────────────────
const List<List<PoseLandmarkType>> _kBones = [
  [PoseLandmarkType.leftEar, PoseLandmarkType.leftEye],
  [PoseLandmarkType.leftEye, PoseLandmarkType.nose],
  [PoseLandmarkType.nose, PoseLandmarkType.rightEye],
  [PoseLandmarkType.rightEye, PoseLandmarkType.rightEar],
  [PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder],
  [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow],
  [PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist],
  [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow],
  [PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist],
  [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip],
  [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip],
  [PoseLandmarkType.leftHip, PoseLandmarkType.rightHip],
  [PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee],
  [PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle],
  [PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee],
  [PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle],
];

class OverlayPainter extends CustomPainter {
  final List<Pose> poses;
  final Size imageSize;
  final InputImageRotation rotation;
  final CameraLensDirection lensDirection;
  final bool aligned;

  const OverlayPainter({
    required this.poses,
    required this.imageSize,
    required this.rotation,
    required this.lensDirection,
    required this.aligned,
  });

  // ── Coordinate translation (from official ML Kit Flutter example) ───────────

  /// Maps a raw ML Kit x-coordinate (in image pixel space) → canvas x.
  double _tx(double x, Size canvas) {
    switch (rotation) {
      case InputImageRotation.rotation90deg:
        return x *
            canvas.width /
            (Platform.isIOS ? imageSize.width : imageSize.height);
      case InputImageRotation.rotation270deg:
        return canvas.width -
            x *
                canvas.width /
                (Platform.isIOS ? imageSize.width : imageSize.height);
      default:
        // 0° or 180°: mirror for front camera
        if (lensDirection == CameraLensDirection.front) {
          return canvas.width - x * canvas.width / imageSize.width;
        }
        return x * canvas.width / imageSize.width;
    }
  }

  /// Maps a raw ML Kit y-coordinate (in image pixel space) → canvas y.
  double _ty(double y, Size canvas) {
    switch (rotation) {
      case InputImageRotation.rotation90deg:
      case InputImageRotation.rotation270deg:
        return y *
            canvas.height /
            (Platform.isIOS ? imageSize.height : imageSize.width);
      default:
        return y * canvas.height / imageSize.height;
    }
  }

  // ── Paint ──────────────────────────────────────────────────────────────────

  @override
  void paint(Canvas canvas, Size size) {
    _drawGuide(canvas, size);
    for (final pose in poses) {
      _drawSkeleton(canvas, size, pose);
    }
  }

  void _drawSkeleton(Canvas canvas, Size size, Pose pose) {
    final color = aligned ? Colors.greenAccent : Colors.redAccent;

    final bonePaint = Paint()
      ..color = color
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final dotFill = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final dotBorder = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    // Bones
    for (final bone in _kBones) {
      final a = pose.landmarks[bone[0]];
      final b = pose.landmarks[bone[1]];
      if (a == null || b == null) continue;
      if (a.likelihood < 0.45 || b.likelihood < 0.45) continue;
      canvas.drawLine(
        Offset(_tx(a.x, size), _ty(a.y, size)),
        Offset(_tx(b.x, size), _ty(b.y, size)),
        bonePaint,
      );
    }

    // Landmark dots
    for (final lm in pose.landmarks.values) {
      if (lm.likelihood < 0.45) continue;
      final pt = Offset(_tx(lm.x, size), _ty(lm.y, size));
      canvas.drawCircle(pt, 6, dotFill);
      canvas.drawCircle(pt, 6, dotBorder);
    }
  }

  void _drawGuide(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.30)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final cx = size.width / 2;
    final headR = size.width * 0.08;
    final headCy = size.height * 0.10 + headR;

    // Head
    canvas.drawCircle(Offset(cx, headCy), headR, paint);

    // Body silhouette
    final bw = size.width * 0.25;
    final top = headCy + headR + 4;
    final bot = size.height * 0.91;
    final mid = top + (bot - top) * 0.45;

    final body = Path()
      ..moveTo(cx - bw * 0.55, top)
      ..lineTo(cx - bw, top + (bot - top) * 0.12)
      ..lineTo(cx - bw * 0.45, mid)
      ..lineTo(cx - bw * 0.45, bot)
      ..lineTo(cx + bw * 0.45, bot)
      ..lineTo(cx + bw * 0.45, mid)
      ..lineTo(cx + bw, top + (bot - top) * 0.12)
      ..lineTo(cx + bw * 0.55, top)
      ..close();
    canvas.drawPath(body, paint);

    // Foot markers
    for (final fx in [cx - bw * 0.45, cx + bw * 0.45]) {
      canvas.drawLine(
        Offset(fx - 14, bot + 6),
        Offset(fx + 14, bot + 6),
        paint..strokeWidth = 3,
      );
    }
  }

  @override
  bool shouldRepaint(OverlayPainter old) =>
      old.poses != poses ||
      old.aligned != aligned ||
      old.imageSize != imageSize ||
      old.rotation != rotation;
}
