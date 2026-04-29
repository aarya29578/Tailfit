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
    final cx = size.width / 2;
    final s = size.height * 0.86 / 8.0;
    final topY = size.height * 0.025;

    final paint = Paint()
      ..color = Colors.white.withValues(alpha: aligned ? 0.55 : 0.30)
      ..strokeWidth = 2.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final headR = s * 0.55;
    final headCy = topY + headR;
    final neckTopY = headCy + headR;
    final neckBotY = neckTopY + s * 0.38;
    final shoulderY = neckBotY + s * 0.05;
    final armpitY = shoulderY + s * 0.38;
    final elbowY = shoulderY + s * 1.50;
    final wristY = elbowY + s * 1.28;
    final waistY = shoulderY + s * 2.20;
    final hipY = waistY + s * 0.60;
    final crotchY = hipY + s * 0.46;
    final kneeY = crotchY + s * 1.78;
    final ankleY = kneeY + s * 1.82;

    final neckW = s * 0.22;
    final shoulderW = s * 1.22;
    final armpitW = s * 1.12;
    // A-pose: arms ~30° from body
    final elbowOutW = s * 1.36;
    final elbowInW = s * 1.06;
    final wristOutW = s * 1.18;
    final wristInW = s * 0.88;
    final waistW = s * 0.78;
    final hipW = s * 0.98;
    final crotchHW = s * 0.16;
    final legCx = s * 0.36;
    final legOutW = s * 0.50;
    final legInW = s * 0.12;

    canvas.drawCircle(Offset(cx, headCy), headR, paint);
    canvas.drawLine(Offset(cx - neckW, neckTopY), Offset(cx - neckW, neckBotY), paint);
    canvas.drawLine(Offset(cx + neckW, neckTopY), Offset(cx + neckW, neckBotY), paint);
    canvas.drawLine(Offset(cx - shoulderW, shoulderY), Offset(cx + shoulderW, shoulderY), paint);

    // Left arm
    canvas.drawPath(Path()..moveTo(cx - shoulderW, shoulderY)..lineTo(cx - elbowOutW, elbowY)..lineTo(cx - wristOutW, wristY), paint);
    canvas.drawPath(Path()..moveTo(cx - armpitW, armpitY)..lineTo(cx - elbowInW, elbowY)..lineTo(cx - wristInW, wristY), paint);
    canvas.drawLine(Offset(cx - wristOutW, wristY), Offset(cx - wristInW, wristY), paint);

    // Right arm
    canvas.drawPath(Path()..moveTo(cx + shoulderW, shoulderY)..lineTo(cx + elbowOutW, elbowY)..lineTo(cx + wristOutW, wristY), paint);
    canvas.drawPath(Path()..moveTo(cx + armpitW, armpitY)..lineTo(cx + elbowInW, elbowY)..lineTo(cx + wristInW, wristY), paint);
    canvas.drawLine(Offset(cx + wristOutW, wristY), Offset(cx + wristInW, wristY), paint);

    // Left torso
    final lTorso = Path()..moveTo(cx - neckW, neckBotY)..lineTo(cx - shoulderW, shoulderY)..lineTo(cx - armpitW, armpitY);
    lTorso.cubicTo(cx - waistW * 1.30, armpitY + (waistY - armpitY) * 0.40, cx - waistW * 1.10, armpitY + (waistY - armpitY) * 0.75, cx - waistW, waistY);
    lTorso.cubicTo(cx - waistW * 0.85, waistY + (hipY - waistY) * 0.50, cx - hipW * 0.90, waistY + (hipY - waistY) * 0.80, cx - hipW, hipY);
    lTorso.lineTo(cx - legCx - crotchHW, crotchY);
    canvas.drawPath(lTorso, paint);

    // Right torso
    final rTorso = Path()..moveTo(cx + neckW, neckBotY)..lineTo(cx + shoulderW, shoulderY)..lineTo(cx + armpitW, armpitY);
    rTorso.cubicTo(cx + waistW * 1.30, armpitY + (waistY - armpitY) * 0.40, cx + waistW * 1.10, armpitY + (waistY - armpitY) * 0.75, cx + waistW, waistY);
    rTorso.cubicTo(cx + waistW * 0.85, waistY + (hipY - waistY) * 0.50, cx + hipW * 0.90, waistY + (hipY - waistY) * 0.80, cx + hipW, hipY);
    rTorso.lineTo(cx + legCx + crotchHW, crotchY);
    canvas.drawPath(rTorso, paint);

    // Left leg
    canvas.drawPath(Path()..moveTo(cx - hipW, hipY)..lineTo(cx - legCx - legOutW, kneeY)..lineTo(cx - legCx - legOutW + s * 0.06, ankleY), paint);
    canvas.drawPath(Path()..moveTo(cx - legCx - crotchHW, crotchY)..lineTo(cx - legCx - legInW, kneeY)..lineTo(cx - legCx - legInW, ankleY), paint);
    canvas.drawLine(Offset(cx - legCx - legOutW + s * 0.06, ankleY), Offset(cx - legCx - legInW, ankleY), paint);

    // Right leg
    canvas.drawPath(Path()..moveTo(cx + hipW, hipY)..lineTo(cx + legCx + legOutW, kneeY)..lineTo(cx + legCx + legOutW - s * 0.06, ankleY), paint);
    canvas.drawPath(Path()..moveTo(cx + legCx + crotchHW, crotchY)..lineTo(cx + legCx + legInW, kneeY)..lineTo(cx + legCx + legInW, ankleY), paint);
    canvas.drawLine(Offset(cx + legCx + legOutW - s * 0.06, ankleY), Offset(cx + legCx + legInW, ankleY), paint);
  }

  @override
  bool shouldRepaint(OverlayPainter old) =>
      old.poses != poses ||
      old.aligned != aligned ||
      old.imageSize != imageSize ||
      old.rotation != rotation;
}
