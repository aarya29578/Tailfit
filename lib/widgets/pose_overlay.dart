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
        return 'Stand straight, arms relaxed at sides';
      case AlignmentState.partial:
        return 'Almost there — let arms hang naturally';
      case AlignmentState.good:
        return 'Perfect! Hold still';
      case AlignmentState.none:
        return 'Stand straight, arms relaxed at sides';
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
  final elbowOutW = s * 1.36; // A-pose: arms ~30° from body, not flared
  final wristOutW = s * 1.18; // wrists near hips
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
  static AlignmentResult calculate({
    required Pose pose,
    required Size canvasSize,
    required Size imageSize,
    required bool isFrontCamera,
    bool isCapturingFront = true, // false = side-profile capture
  }) {
    final lm = pose.landmarks;

    Offset scale(PoseLandmark l) {
      double x = l.x / imageSize.width * canvasSize.width;
      final double y = l.y / imageSize.height * canvasSize.height;
      if (isFrontCamera) x = canvasSize.width - x;
      return Offset(x, y);
    }

    PoseLandmark? vis(PoseLandmarkType t, {double threshold = 0.4}) {
      final l = lm[t];
      return (l != null && l.likelihood >= threshold) ? l : null;
    }

    if (isCapturingFront) {
      return _checkFront(pose, canvasSize, scale, vis);
    } else {
      return _checkSide(pose, canvasSize, scale, vis);
    }
  }

  // ── Front capture: both shoulders visible, nose centred ───────────────────
  static AlignmentResult _checkFront(
    Pose pose,
    Size canvasSize,
    Offset Function(PoseLandmark) scale,
    PoseLandmark? Function(PoseLandmarkType, {double threshold}) vis,
  ) {
    final nose      = vis(PoseLandmarkType.nose);
    final lShoulder = vis(PoseLandmarkType.leftShoulder);
    final rShoulder = vis(PoseLandmarkType.rightShoulder);
    final lAnkle    = vis(PoseLandmarkType.leftAnkle,  threshold: 0.25);
    final rAnkle    = vis(PoseLandmarkType.rightAnkle, threshold: 0.25);
    final lKnee     = vis(PoseLandmarkType.leftKnee,   threshold: 0.30);
    final rKnee     = vis(PoseLandmarkType.rightKnee,  threshold: 0.30);

    if (nose == null && lShoulder == null && rShoulder == null) {
      return const AlignmentResult(state: AlignmentState.none, score: 0);
    }

    // More lenient thresholds — the previous values were too strict and the
    // border stayed red even when the user was clearly in frame.
    final headOk  = nose != null && scale(nose).dy < canvasSize.height * 0.55;
    final ankle   = lAnkle ?? rAnkle;
    final knee    = lKnee  ?? rKnee;
    final feetOk  = ankle != null && scale(ankle).dy > canvasSize.height * 0.55;
    final kneesOk = knee  != null && scale(knee).dy  > canvasSize.height * 0.50;

    double centreX;
    if (nose != null) {
      centreX = scale(nose).dx / canvasSize.width;
    } else if (lShoulder != null && rShoulder != null) {
      centreX = (scale(lShoulder).dx + scale(rShoulder).dx) / 2 / canvasSize.width;
    } else {
      centreX = 0.5;
    }
    final centred = centreX > 0.10 && centreX < 0.90;

    String centreHint = '';
    if (centreX <= 0.10) centreHint = 'Step right — you\'re off to one side';
    if (centreX >= 0.90) centreHint = 'Step left — you\'re off to one side';

    if (headOk && feetOk && centred) {
      return const AlignmentResult(state: AlignmentState.good,    score: 1.0, hint: 'Hold still…');
    }
    if (!centred) {
      return AlignmentResult(state: AlignmentState.poor, score: 0.3,
          hint: centreHint.isNotEmpty ? centreHint : 'Centre yourself in frame');
    }
    if (headOk && kneesOk && !feetOk) {
      return const AlignmentResult(state: AlignmentState.partial,  score: 0.7, hint: 'Move back a little — feet not in frame');
    }
    if (headOk && !kneesOk && !feetOk) {
      return const AlignmentResult(state: AlignmentState.partial,  score: 0.5, hint: 'Move further back — show full body');
    }
    if (!headOk) {
      return const AlignmentResult(state: AlignmentState.poor,    score: 0.2, hint: 'Move back — head not fully in frame');
    }
    return const AlignmentResult(state: AlignmentState.poor, score: 0.2, hint: 'Move back until full body is visible');
  }

  // ── Side capture: use ears for head, one shoulder for centre ─────────────
  // From the side, nose protrudes forward so centring on nose gives false
  // off-centre readings. Use ear + visible shoulder instead.
  static AlignmentResult _checkSide(
    Pose pose,
    Size canvasSize,
    Offset Function(PoseLandmark) scale,
    PoseLandmark? Function(PoseLandmarkType, {double threshold}) vis,
  ) {
    // Lower thresholds — side profile is harder for ML Kit.
    final lEar      = vis(PoseLandmarkType.leftEar,     threshold: 0.20);
    final rEar      = vis(PoseLandmarkType.rightEar,    threshold: 0.20);
    final nose      = vis(PoseLandmarkType.nose,        threshold: 0.25);
    final lShoulder = vis(PoseLandmarkType.leftShoulder,  threshold: 0.25);
    final rShoulder = vis(PoseLandmarkType.rightShoulder, threshold: 0.25);
    final lAnkle    = vis(PoseLandmarkType.leftAnkle,   threshold: 0.20);
    final rAnkle    = vis(PoseLandmarkType.rightAnkle,  threshold: 0.20);
    final lKnee     = vis(PoseLandmarkType.leftKnee,    threshold: 0.20);
    final rKnee     = vis(PoseLandmarkType.rightKnee,   threshold: 0.20);
    final lHip      = vis(PoseLandmarkType.leftHip,     threshold: 0.25);
    final rHip      = vis(PoseLandmarkType.rightHip,    threshold: 0.25);

    // No body detected at all.
    final ear       = lEar ?? rEar;
    final shoulder  = lShoulder ?? rShoulder;
    final hip       = lHip ?? rHip;
    if (ear == null && nose == null && shoulder == null) {
      return const AlignmentResult(state: AlignmentState.none, score: 0,
          hint: 'Turn sideways · step back · full body in frame');
    }

    // ── Head visible (ear or nose in upper portion) ────────────────────────
    final headRef  = ear ?? nose;
    final headOk   = headRef != null && scale(headRef).dy < canvasSize.height * 0.50;

    // ── Feet / knees visible in lower portion ─────────────────────────────
    final ankle    = lAnkle ?? rAnkle;
    final knee     = lKnee  ?? rKnee;
    final feetOk   = ankle != null && scale(ankle).dy > canvasSize.height * 0.60;
    final kneesOk  = knee  != null && scale(knee).dy  > canvasSize.height * 0.55;

    // ── Centring: use hip or shoulder (body midpoint, not nose) ───────────
    final centreRef = hip ?? shoulder ?? headRef;
    final centreX   = centreRef != null
        ? scale(centreRef).dx / canvasSize.width
        : 0.5;
    final centred = centreX > 0.12 && centreX < 0.88;

    String centreHint = '';
    if (centreX <= 0.12) centreHint = 'Shift right — you\'re too far to one side';
    if (centreX >= 0.88) centreHint = 'Shift left — you\'re too far to one side';

    // ── Result ────────────────────────────────────────────────────────────
    if (headOk && feetOk && centred) {
      return const AlignmentResult(state: AlignmentState.good,   score: 1.0, hint: 'Hold still…');
    }
    if (!centred) {
      return AlignmentResult(state: AlignmentState.poor, score: 0.3,
          hint: centreHint.isNotEmpty ? centreHint : 'Centre yourself in frame');
    }
    if (headOk && kneesOk && !feetOk) {
      return const AlignmentResult(state: AlignmentState.partial, score: 0.7, hint: 'Move back a little — feet not in frame');
    }
    if (headOk && !kneesOk && !feetOk) {
      return const AlignmentResult(state: AlignmentState.partial, score: 0.5, hint: 'Move further back — full body needed');
    }
    if (!headOk) {
      return const AlignmentResult(state: AlignmentState.poor,   score: 0.2, hint: 'Move back — head not in frame');
    }
    return const AlignmentResult(state: AlignmentState.poor, score: 0.2, hint: 'Move back until full body is visible');
  }
}

class AlignmentResult {
  final AlignmentState state;
  final double score; // 0.0 – 1.0
  final String hint;  // specific actionable instruction
  const AlignmentResult({required this.state, required this.score, this.hint = ''});
}

// ─── Body guide outline painter ───────────────────────────────────────────────
//
// Draws a realistic 8-head-proportion human silhouette.
// The `color` parameter is animated by the parent based on alignment state.

class BodyGuidePainter extends CustomPainter {
  final Color color;
  final double opacity;
  final String label;
  final bool isFront;

  const BodyGuidePainter({
    required this.color,
    this.opacity = 1.0,
    required this.label,
    this.isFront = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color.withValues(alpha: (0.55 * opacity).clamp(0.0, 1.0))
      ..strokeWidth = 2.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (isFront) {
      _drawFrontSilhouette(canvas, size, p);
    } else {
      _drawSideSilhouette(canvas, size, p);
    }
    _drawLabel(canvas, size, color, opacity, label);
  }

  void _drawFrontSilhouette(Canvas canvas, Size size, Paint p) {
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
    // A-pose: arms hang ~30° from body — elbows & wrists brought in from T-pose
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

    canvas.drawCircle(Offset(cx, headCy), headR, p);

    canvas.drawLine(Offset(cx - neckW, neckTopY), Offset(cx - neckW, neckBotY), p);
    canvas.drawLine(Offset(cx + neckW, neckTopY), Offset(cx + neckW, neckBotY), p);

    canvas.drawLine(Offset(cx - shoulderW, shoulderY), Offset(cx + shoulderW, shoulderY), p);

    // Left arm
    canvas.drawPath(
      Path()
        ..moveTo(cx - shoulderW, shoulderY)
        ..lineTo(cx - elbowOutW, elbowY)
        ..lineTo(cx - wristOutW, wristY),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(cx - armpitW, armpitY)
        ..lineTo(cx - elbowInW, elbowY)
        ..lineTo(cx - wristInW, wristY),
      p,
    );
    canvas.drawLine(Offset(cx - wristOutW, wristY), Offset(cx - wristInW, wristY), p);

    // Right arm
    canvas.drawPath(
      Path()
        ..moveTo(cx + shoulderW, shoulderY)
        ..lineTo(cx + elbowOutW, elbowY)
        ..lineTo(cx + wristOutW, wristY),
      p,
    );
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

    // Right torso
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

    // Right leg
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
  }

  // Side-profile silhouette (person standing sideways, facing right).
  void _drawSideSilhouette(Canvas canvas, Size size, Paint p) {
    final cx = size.width / 2;
    final s = size.height * 0.86 / 8.0;
    final topY = size.height * 0.025;

    final headR = s * 0.55;
    final headCy = topY + headR;
    final neckTopY = headCy + headR;
    final neckBotY = neckTopY + s * 0.38;
    final shoulderY = neckBotY + s * 0.05;
    final elbowY = shoulderY + s * 1.50;
    final wristY = elbowY + s * 1.28;
    final waistY = shoulderY + s * 2.20;
    final hipY = waistY + s * 0.60;
    final crotchY = hipY + s * 0.46;
    final kneeY = crotchY + s * 1.78;
    final ankleY = kneeY + s * 1.82;

    // Side-view body depth (narrower than front)
    final nw = s * 0.17;   // neck half-width
    final bf = s * 0.28;   // front-of-body offset from centre (chest side)
    final bb = s * 0.24;   // back-of-body offset from centre (spine side)

    // Head
    canvas.drawCircle(Offset(cx, headCy), headR, p);

    // Neck
    canvas.drawLine(Offset(cx - nw, neckTopY), Offset(cx - nw, neckBotY), p);
    canvas.drawLine(Offset(cx + nw, neckTopY), Offset(cx + nw, neckBotY), p);

    // Shoulder line (shorter from side)
    canvas.drawLine(Offset(cx - bb, shoulderY), Offset(cx + bf * 0.7, shoulderY), p);

    // Front body edge: chest protrusion → belly → front hip
    canvas.drawPath(
      Path()
        ..moveTo(cx + nw, neckBotY)
        ..cubicTo(
          cx + bf * 1.5, shoulderY + s * 0.30,
          cx + bf * 1.4, shoulderY + s * 0.95,
          cx + bf * 1.1, waistY,
        )
        ..cubicTo(
          cx + bf * 1.1, waistY + (hipY - waistY) * 0.45,
          cx + bf * 1.25, hipY - s * 0.12,
          cx + bf * 0.95, hipY,
        )
        ..lineTo(cx + bf * 0.55, crotchY),
      p,
    );

    // Back body edge: upper back → slight lumbar curve → back hip
    canvas.drawPath(
      Path()
        ..moveTo(cx - nw, neckBotY)
        ..cubicTo(
          cx - bb * 1.15, shoulderY + s * 0.40,
          cx - bb * 1.05, waistY - s * 0.25,
          cx - bb * 0.80, waistY,
        )
        ..cubicTo(
          cx - bb * 0.80, waistY + (hipY - waistY) * 0.40,
          cx - bb * 1.15, hipY - s * 0.10,
          cx - bb * 0.90, hipY,
        )
        ..lineTo(cx - bb * 0.40, crotchY),
      p,
    );

    // Visible arm (hanging at front side)
    final aOut = cx + bf + s * 0.22;
    final aIn  = cx + bf + s * 0.02;
    canvas.drawPath(
      Path()
        ..moveTo(aOut, shoulderY + s * 0.08)
        ..lineTo(aOut + s * 0.04, elbowY)
        ..lineTo(aOut + s * 0.02, wristY),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(aIn, shoulderY + s * 0.32)
        ..lineTo(aIn + s * 0.03, elbowY)
        ..lineTo(aIn + s * 0.01, wristY),
      p,
    );
    canvas.drawLine(Offset(aOut + s * 0.02, wristY), Offset(aIn + s * 0.01, wristY), p);

    // Front leg
    canvas.drawPath(
      Path()
        ..moveTo(cx + bf * 0.55, crotchY)
        ..lineTo(cx + s * 0.22, kneeY)
        ..lineTo(cx + s * 0.22, ankleY),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(cx - bb * 0.15, crotchY)
        ..lineTo(cx - s * 0.05, kneeY)
        ..lineTo(cx - s * 0.05, ankleY),
      p,
    );
    canvas.drawLine(Offset(cx + s * 0.22, ankleY), Offset(cx - s * 0.05, ankleY), p);

    // Back leg (slightly behind)
    canvas.drawPath(
      Path()
        ..moveTo(cx - bb * 0.40, crotchY)
        ..lineTo(cx - s * 0.14, kneeY)
        ..lineTo(cx - s * 0.14, ankleY),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(cx - bb * 0.90, crotchY)
        ..lineTo(cx - s * 0.38, kneeY)
        ..lineTo(cx - s * 0.38, ankleY),
      p,
    );
    canvas.drawLine(Offset(cx - s * 0.14, ankleY), Offset(cx - s * 0.38, ankleY), p);
  }

  static void _drawLabel(Canvas canvas, Size size, Color color, double opacity, String label) {
    final cx = size.width / 2;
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
      old.color != color || old.opacity != opacity || old.label != label || old.isFront != isFront;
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
