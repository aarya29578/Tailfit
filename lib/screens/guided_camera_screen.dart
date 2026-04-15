// lib/screens/guided_camera_screen.dart
//
// Real-time guided pose camera overlay using Google ML Kit Pose Detection.
//
// KEY FIXES vs. previous version:
//   • InputImage uses Size (not math.Point) — fixes silent runtime crash
//   • NV21 single-plane extraction matches official ML Kit Flutter example
//   • Rotation compensation accounts for device orientation + lens direction
//   • isBusy flag prevents frame pile-up without dropping all frames
//   • setState only called when mounted

import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import '../services/pose_service.dart';
import '../widgets/overlay_painter.dart';

// Official rotation map from google_mlkit_flutter example
const Map<DeviceOrientation, int> _kOrientations = {
  DeviceOrientation.portraitUp: 0,
  DeviceOrientation.landscapeLeft: 90,
  DeviceOrientation.portraitDown: 180,
  DeviceOrientation.landscapeRight: 270,
};

class GuidedCameraScreen extends StatefulWidget {
  const GuidedCameraScreen({super.key});

  @override
  State<GuidedCameraScreen> createState() => _GuidedCameraScreenState();
}

class _GuidedCameraScreenState extends State<GuidedCameraScreen>
    with WidgetsBindingObserver {
  // ── Camera ────────────────────────────────────────────────────────────────
  CameraController? _ctrl;
  bool _cameraReady = false;
  CameraLensDirection _lensDir = CameraLensDirection.front;

  // ── Pose ──────────────────────────────────────────────────────────────────
  final PoseService _poseService = PoseService();
  List<Pose> _poses = [];
  bool _isBusy = false;

  // Dimensions of the last processed frame (in buffer space)
  Size _imageSize = const Size(480, 640);
  InputImageRotation _rotation = InputImageRotation.rotation270deg;

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startCamera();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_ctrl == null || !_ctrl!.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      _ctrl?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _startCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ctrl?.dispose();
    _poseService.dispose();
    super.dispose();
  }

  // ── Camera init ───────────────────────────────────────────────────────────

  Future<void> _startCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;

      final cam = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      _lensDir = cam.lensDirection;

      _ctrl = CameraController(
        cam,
        ResolutionPreset.medium, // 480×640 — good balance for ML Kit
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21, // Android NV21 single-plane
      );

      await _ctrl!.initialize();
      if (!mounted) return;

      setState(() => _cameraReady = true);
      await _ctrl!.startImageStream(_onFrame);
      debugPrint('[Camera] stream started');
    } catch (e) {
      debugPrint('[Camera] init error: $e');
    }
  }

  // ── Frame pipeline ────────────────────────────────────────────────────────

  Future<void> _onFrame(CameraImage image) async {
    if (_isBusy || !mounted) return;
    _isBusy = true;

    final inputImage = _toInputImage(image);
    if (inputImage == null) {
      _isBusy = false;
      return;
    }

    final poses = await _poseService.detect(inputImage);

    if (mounted) {
      setState(() => _poses = poses);
    }
    _isBusy = false;
  }

  // ── InputImage construction (mirrors official ML Kit Flutter example) ─────

  InputImage? _toInputImage(CameraImage image) {
    final camera = _ctrl?.description;
    if (camera == null) return null;

    // 1. Compute rotation compensation
    InputImageRotation? rotation;
    if (Platform.isAndroid) {
      final deviceOrientationDeg =
          _kOrientations[_ctrl!.value.deviceOrientation] ?? 0;

      int compensated;
      if (camera.lensDirection == CameraLensDirection.front) {
        compensated = (camera.sensorOrientation + deviceOrientationDeg) % 360;
      } else {
        compensated =
            (camera.sensorOrientation - deviceOrientationDeg + 360) % 360;
      }
      rotation = InputImageRotationValue.fromRawValue(compensated);
    } else {
      rotation = InputImageRotationValue.fromRawValue(camera.sensorOrientation);
    }
    if (rotation == null) return null;

    // 2. Validate format
    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) {
      debugPrint('[Camera] unknown image format: ${image.format.raw}');
      return null;
    }
    if (Platform.isAndroid && format != InputImageFormat.nv21) {
      debugPrint('[Camera] expected nv21 but got $format');
      return null;
    }
    if (Platform.isIOS && format != InputImageFormat.bgra8888) {
      debugPrint('[Camera] expected bgra8888 but got $format');
      return null;
    }

    // 3. NV21 on Android → single plane from camera plugin
    if (image.planes.length != 1) {
      debugPrint('[Camera] expected 1 plane but got ${image.planes.length}');
      return null;
    }
    final plane = image.planes.first;

    // 4. Save for the painter
    _imageSize = Size(image.width.toDouble(), image.height.toDouble());
    _rotation = rotation;

    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: _imageSize, // ← was math.Point (broken). Now Size (correct).
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  // ── Alignment check ───────────────────────────────────────────────────────
  // Uses raw (unrotated) image pixel coordinates from ML Kit.
  // For rotation 90°/270° the "visual width" == imageSize.height, etc.

  bool get _isAligned {
    if (_poses.isEmpty) return false;
    final lm = _poses.first.landmarks;

    PoseLandmark? get(PoseLandmarkType t) {
      final l = lm[t];
      return (l != null && l.likelihood > 0.50) ? l : null;
    }

    final nose = get(PoseLandmarkType.nose);
    final ls = get(PoseLandmarkType.leftShoulder);
    final rs = get(PoseLandmarkType.rightShoulder);
    if (nose == null || ls == null || rs == null) return false;

    // For 90°/270° rotation: x axis in buffer = vertical on screen
    //                         y axis in buffer = horizontal on screen
    final bool rotated = _rotation == InputImageRotation.rotation90deg ||
        _rotation == InputImageRotation.rotation270deg;

    final visW = rotated ? _imageSize.height : _imageSize.width;
    final visH = rotated ? _imageSize.width : _imageSize.height;

    final noseVisX = rotated ? nose.y / visW : nose.x / visW;
    final noseVisY = rotated ? nose.x / visH : nose.y / visH;

    // Nose: centred and in upper 35 %
    if (noseVisX < 0.15 || noseVisX > 0.85) return false;
    if (noseVisY > 0.35) return false;

    // Shoulders visible and within 10–90 % width
    final lsVisX = rotated ? ls.y / visW : ls.x / visW;
    final rsVisX = rotated ? rs.y / visW : rs.x / visW;
    if (lsVisX < 0.10 || lsVisX > 0.90) return false;
    if (rsVisX < 0.10 || rsVisX > 0.90) return false;

    // Shoulder span sanity (not too close / too far)
    final span = (lsVisX - rsVisX).abs();
    if (span < 0.12 || span > 0.75) return false;

    return true;
  }

  // ── UI ─────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: !_cameraReady
            ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 12),
                    Text('Initialising camera…',
                        style: TextStyle(color: Colors.white)),
                  ],
                ),
              )
            : _buildStack(context),
      ),
    );
  }

  Widget _buildStack(BuildContext context) {
    final Color borderColor = _poses.isEmpty
        ? Colors.white30
        : _isAligned
            ? Colors.greenAccent
            : Colors.redAccent;

    return Stack(
      fit: StackFit.expand,
      children: [
        // ① Camera preview (mirroring handled by CameraPreview internally)
        CameraPreview(_ctrl!),

        // ② Pose overlay — ALWAYS on top of preview
        CustomPaint(
          painter: OverlayPainter(
            poses: _poses,
            imageSize: _imageSize,
            rotation: _rotation,
            lensDirection: _lensDir,
            aligned: _isAligned,
          ),
        ),

        // ③ Animated border glow
        IgnorePointer(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              border: Border.all(color: borderColor, width: 5),
            ),
          ),
        ),

        // ④ Status bar (top)
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            color: Colors.black54,
            child: Text(
              _statusText,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _poses.isEmpty
                    ? Colors.white70
                    : _isAligned
                        ? Colors.greenAccent
                        : Colors.orangeAccent,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        ),

        // ⑤ Back button
        Positioned(
          top: 40,
          left: 8,
          child: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
            onPressed: () => Navigator.pop(context, false),
          ),
        ),

        // ⑥ Capture button (bottom)
        Positioned(
          bottom: 32,
          left: 0,
          right: 0,
          child: Center(
            child: GestureDetector(
              onTap: _isAligned ? () => Navigator.pop(context, true) : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isAligned ? Colors.greenAccent : Colors.white24,
                  border: Border.all(color: Colors.white, width: 3),
                ),
                child: Icon(
                  Icons.camera_alt,
                  color: _isAligned ? Colors.black : Colors.white54,
                  size: 30,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  String get _statusText {
    if (_poses.isEmpty) return 'No body detected — stand in frame';
    if (_isAligned) return '✓ Aligned! Tap to capture';
    return 'Adjust your position';
  }
}
