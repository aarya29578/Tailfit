// lib/widgets/pose_overlay.dart
//
// Two painters + an alignment calculator for the guided capture screen.
//
//  ┌──────────────────────────────────────────────────────────────────────┐
//  │  BodyGuidePainter   – static white human silhouette as a guide frame │
//  │  PoseSkeleton Painter – live ML Kit landmarks + connecting lines      │
//  │  AlignmentCalculator  – scores how well landmarks match the guide     │
//  └──────────────────────────────────────────────────────────────────────┘

import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

// ─── Alignment state ──────────────────────────────────────────────────────────

enum AlignmentState { none, poor, partial, good }

extension AlignmentStateColor on AlignmentState {
  Color get color {
    switch (this) {
      case AlignmentState.poor:
        return const Color(0xFFFF3B30); // red
      case AlignmentState.partial:
        return const Color(0xFFFFCC00); // yellow
      case AlignmentState.good:
        return const Color(0xFF34C759); // green
      case AlignmentState.none:
        return Colors.white;
    }
  }

  String get instruction {
    switch (this) {
      case AlignmentState.poor:
        return 'Stand inside the outline';
      case AlignmentState.partial:
        return 'Almost there — adjust slightly';
      case AlignmentState.good:
        return 'Perfect! Hold still';
      case AlignmentState.none:
        return 'Stand inside the outline';
    }
  }
}

// ─── Guide geometry helpers ───────────────────────────────────────────────────

/// Returns the ideal (normalised 0-1) positions of the key pose landmarks
/// that are checked for alignment.  Coordinates are screen-fraction, so
/// they must be multiplied by the actual canvas size before use.
Map<PoseLandmarkType, Offset> idealLandmarks(Size size) {
  const cx = 0.5;
  final s = size.height * 0.86 / 8.0; // 1 unit = 1/8 of guide height
  final topY = size.height * 0.025;

  // These must match _BodyGuidePainter's key Y positions (see below).
  final headR = s * 0.55;
  final headCy = topY + headR;
  final neckBotY = headCy + headR + s * 0.38;
  final shoulderY = neckBotY + s * 0.05;
  final elbowY = shoulderY + s * 1.50;
  final wristY = elbowY + s * 1.28;
  final waistY = shoulderY + s * 2.20;
  final hipY = waistY + s * 0.60;
  final crotchY = hipY + s * 0.46;
  final kneeY = crotchY + s * 1.78;
  final ankleY = kneeY + s * 1.82;

  final shoulderW = s * 1.22;
  final elbowOutW = s * 1.54;
  final wristOutW = s * 1.34;
  final hipW = s * 0.98;
  final legCx = s * 0.36;
  final legOutW = s * 0.50;

  final w = size.width;
  final h = size.height;

  return {
    PoseLandmarkType.nose: Offset(cx * w, headCy / h * h),
    PoseLandmarkType.leftShoulder: Offset((cx - shoulderW / w) * w, shoulderY),
    PoseLandmarkType.rightShoulder: Offset((cx + shoulderW / w) * w, shoulderY),
    PoseLandmarkType.leftElbow:
        Offset((cx - elbowOutW / w) * w, elbowY),
    PoseLandmarkType.rightElbow:
        Offset((cx + elbowOutW / w) * w, elbowY),
    PoseLandmarkType.leftWrist:
        Offset((cx - wristOutW / w) * w, wristY),
    PoseLandmarkType.rightWrist:
        Offset((cx + wristOutW / w) * w, wristY),
    PoseLandmarkType.leftHip:
        Offset((cx - hipW / w) * w, hipY),
    PoseLandmarkType.rightHip:
        Offset((cx + hipW / w) * w, hipY),
    PoseLandmarkType.leftKnee:
        Offset((cx - legCx / w * w - legOutW / w * w), kneeY),
    PoseLandmarkType.rightKnee:
        Offset((cx + legCx / w * w + legOutW / w * w), kneeY),
    PoseLandmarkType.leftAnkle:
        Offset((cx - legCx / w * w - legOutW / w * w), ankleY),
    PoseLandmarkType.rightAnkle:
        Offset((cx + legCx / w * w + legOutW / w * w), ankleY),
  };
}

// ─── Alignment calculator ────────────────────────────────────────────────────

class AlignmentCalculator {
  /// Tolerance: how close a landmark must be (as a fraction of screen height)
  /// to count as "matched".
  static const double _tolerance = 0.08;

  static AlignmentResult calculate({
    required Pose pose,
    required Size canvasSize,
    required Size imageSize,
    required bool isFrontCamera,
  }) {
    final ideal = idealLandmarks(canvasSize);
    final checked = <PoseLandmarkType>[
      PoseLandmarkType.leftShoulder,
      PoseLandmarkType.rightShoulder,
      PoseLandmarkType.leftHip,
      PoseLandmarkType.rightHip,
      PoseLandmarkType.leftKnee,
      PoseLandmarkType.rightKnee,
      PoseLandmarkType.leftAnkle,
      PoseLandmarkType.rightAnkle,
    ];

    int matched = 0;
    int total = 0;

    for (final type in checked) {
      final landmark = pose.landmarks[type];
      final target = ideal[type];
      if (landmark == null || target == null) continue;

      // Scale landmark from image coords to canvas coords
      double lx = landmark.x / imageSize.width * canvasSize.width;
      double ly = landmark.y / imageSize.height * canvasSize.height;
      // Front camera mirrors horizontally
      if (isFrontCamera) lx = canvasSize.width - lx;

      final dist = (Offset(lx, ly) - target).distance;
      final threshold = canvasSize.height * _tolerance;
      total++;
      if (dist < threshold) matched++;
    }

    if (total == 0) return const AlignmentResult(state: AlignmentState.none, score: 0);
    final score = matched / total;
    AlignmentState state;
    if (score >= 0.85) {
      state = AlignmentState.good;
    } else if (score >= 0.50) {
      state = AlignmentState.partial;
    } else {
      state = AlignmentState.poor;
    }
    return AlignmentResult(state: state, score: score);
  }
}

class AlignmentResult {
  final AlignmentState state;
  final double score; // 0.0 – 1.0
  const AlignmentResult({required this.state, required this.score});
}

// ─── Body guide outline painter ───────────────────────────────────────────────
//
// Draws a realistic 8-head-proportion human silhouette.
// The `color` parameter is animated by the parent based on alignment state.

class BodyGuidePainter extends CustomPainter {
  final Color color;
  final double opacity;
  final String label;

  const BodyGuidePainter({
    required this.color,
    this.opacity = 1.0,
    required this.label,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color.withValues(alpha: (0.55 * opacity).clamp(0.0, 1.0))
      ..strokeWidth = 2.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final cx = size.width / 2;
    final s = size.height * 0.86 / 8.0;
    final topY = size.height * 0.025;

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
    final elbowOutW = s * 1.54;
    final elbowInW = s * 1.17;
    final wristOutW = s * 1.34;
    final wristInW = s * 1.00;
    final waistW = s * 0.78;
    final hipW = s * 0.98;
    final crotchHW = s * 0.16;
    final legCx = s * 0.36;
    final legOutW = s * 0.50;
    final legInW = s * 0.12;

    // Head
    canvas.drawCircle(Offset(cx, headCy), headR, p);

    // Neck
    canvas.drawLine(Offset(cx - neckW, neckTopY), Offset(cx - neckW, neckBotY), p);
    canvas.drawLine(Offset(cx + neckW, neckTopY), Offset(cx + neckW, neckBotY), p);

    // Shoulder bar
    canvas.drawLine(Offset(cx - shoulderW, shoulderY), Offset(cx + shoulderW, shoulderY), p);

    // Left arm – outer edge
    canvas.drawPath(
      Path()
        ..moveTo(cx - shoulderW, shoulderY)
        ..lineTo(cx - elbowOutW, elbowY)
        ..lineTo(cx - wristOutW, wristY),
      p,
    );
    // Left arm – inner edge
    canvas.drawPath(
      Path()
        ..moveTo(cx - armpitW, armpitY)
        ..lineTo(cx - elbowInW, elbowY)
        ..lineTo(cx - wristInW, wristY),
      p,
    );
    canvas.drawLine(Offset(cx - wristOutW, wristY), Offset(cx - wristInW, wristY), p);

    // Right arm – outer edge
    canvas.drawPath(
      Path()
        ..moveTo(cx + shoulderW, shoulderY)
        ..lineTo(cx + elbowOutW, elbowY)
        ..lineTo(cx + wristOutW, wristY),
      p,
    );
    // Right arm – inner edge
    canvas.drawPath(
      Path()
        ..moveTo(cx + armpitW, armpitY)
        ..lineTo(cx + elbowInW, elbowY)
        ..lineTo(cx + wristInW, wristY),
      p,
    );
    canvas.drawLine(Offset(cx + wristOutW, wristY), Offset(cx + wristInW, wristY), p);

    // Left torso
    final lTorso = Path()
      ..moveTo(cx - neckW, neckBotY)
      ..lineTo(cx - shoulderW, shoulderY)
      ..lineTo(cx - armpitW, armpitY);
    lTorso.cubicTo(
      cx - waistW * 1.30, armpitY + (waistY - armpitY) * 0.40,
      cx - waistW * 1.10, armpitY + (waistY - armpitY) * 0.75,
      cx - waistW, waistY,
    );
    lTorso.cubicTo(
      cx - waistW * 0.85, waistY + (hipY - waistY) * 0.50,
      cx - hipW * 0.90, waistY + (hipY - waistY) * 0.80,
      cx - hipW, hipY,
    );
    lTorso.lineTo(cx - legCx - crotchHW, crotchY);
    canvas.drawPath(lTorso, p);

    // Right torso (mirror)
    final rTorso = Path()
      ..moveTo(cx + neckW, neckBotY)
      ..lineTo(cx + shoulderW, shoulderY)
      ..lineTo(cx + armpitW, armpitY);
    rTorso.cubicTo(
      cx + waistW * 1.30, armpitY + (waistY - armpitY) * 0.40,
      cx + waistW * 1.10, armpitY + (waistY - armpitY) * 0.75,
      cx + waistW, waistY,
    );
    rTorso.cubicTo(
      cx + waistW * 0.85, waistY + (hipY - waistY) * 0.50,
      cx + hipW * 0.90, waistY + (hipY - waistY) * 0.80,
      cx + hipW, hipY,
    );
    rTorso.lineTo(cx + legCx + crotchHW, crotchY);
    canvas.drawPath(rTorso, p);

    // Left leg
    canvas.drawPath(
      Path()
        ..moveTo(cx - hipW, hipY)
        ..lineTo(cx - legCx - legOutW, kneeY)
        ..lineTo(cx - legCx - legOutW + s * 0.06, ankleY),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(cx - legCx - crotchHW, crotchY)
        ..lineTo(cx - legCx - legInW, kneeY)
        ..lineTo(cx - legCx - legInW, ankleY),
      p,
    );
    canvas.drawLine(
      Offset(cx - legCx - legOutW + s * 0.06, ankleY),
      Offset(cx - legCx - legInW, ankleY),
      p,
    );

    // Right leg (mirror)
    canvas.drawPath(
      Path()
        ..moveTo(cx + hipW, hipY)
        ..lineTo(cx + legCx + legOutW, kneeY)
        ..lineTo(cx + legCx + legOutW - s * 0.06, ankleY),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(cx + legCx + crotchHW, crotchY)
        ..lineTo(cx + legCx + legInW, kneeY)
        ..lineTo(cx + legCx + legInW, ankleY),
      p,
    );
    canvas.drawLine(
      Offset(cx + legCx + legOutW - s * 0.06, ankleY),
      Offset(cx + legCx + legInW, ankleY),
      p,
    );

    // Label (FRONT / SIDE)
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: color.withValues(alpha: 0.75 * opacity),
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.5,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    tp.layout();
    tp.paint(canvas, Offset(cx - tp.width / 2, size.height * 0.955));
  }

  @override
  bool shouldRepaint(BodyGuidePainter old) =>
      old.color != color || old.opacity != opacity || old.label != label;
}

// ─── Live pose skeleton painter ──────────────────────────────────────────────

class PoseSkeletonPainter extends CustomPainter {
  final Pose pose;
  final Size imageSize;
  final bool isFrontCamera;
  final Color color;

  static const _connections = [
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

  const PoseSkeletonPainter({
    required this.pose,
    required this.imageSize,
    required this.isFrontCamera,
    required this.color,
  });

  Offset _scale(PoseLandmark lm, Size canvas) {
    double x = lm.x / imageSize.width * canvas.width;
    double y = lm.y / imageSize.height * canvas.height;
    if (isFrontCamera) x = canvas.width - x;
    return Offset(x, y);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = color.withValues(alpha: 0.7)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final dotPaint = Paint()
      ..color = color.withValues(alpha: 0.9)
      ..style = PaintingStyle.fill;

    // Draw connections
    for (final pair in _connections) {
      final a = pose.landmarks[pair[0]];
      final b = pose.landmarks[pair[1]];
      if (a == null || b == null) continue;
      if (a.likelihood < 0.4 || b.likelihood < 0.4) continue;
      canvas.drawLine(_scale(a, size), _scale(b, size), linePaint);
    }

    // Draw landmark dots
    for (final lm in pose.landmarks.values) {
      if (lm.likelihood < 0.4) continue;
      canvas.drawCircle(_scale(lm, size), 4.0, dotPaint);
    }
  }

  @override
  bool shouldRepaint(PoseSkeletonPainter old) => true;
}
