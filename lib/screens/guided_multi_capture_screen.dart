// lib/screens/guided_multi_capture_screen.dart
import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../services/api_service.dart';
import '../services/scale_service.dart';

class GuidedMultiCaptureScreen extends StatefulWidget {
  const GuidedMultiCaptureScreen({super.key});

  @override
  State<GuidedMultiCaptureScreen> createState() => _GuidedMultiCaptureScreenState();
}

enum _AngleStep { front, side, back }

class _GuidedMultiCaptureScreenState extends State<GuidedMultiCaptureScreen> {
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isInitialized = false;
  bool _isProcessing = false;

  // Timer / countdown (match guided_capture_screen)
  int _timerDelay = 0;
  int _countdown = 0;
  Timer? _countdownTimer;

  // Pose validation message bar
  String _messageBar = '';

  // Steps
  final List<_AngleStep> _steps = const [_AngleStep.front, _AngleStep.side, _AngleStep.back];
  int _currentIndex = 0;
  final List<String?> _capturedPaths = [null, null, null];

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        _cameraController = CameraController(
          _cameras![0],
          ResolutionPreset.veryHigh,
          enableAudio: false,
          imageFormatGroup: ImageFormatGroup.jpeg,
        );
        await _cameraController!.initialize();
        await _cameraController!.setFlashMode(FlashMode.off);
        await _cameraController!.setFocusMode(FocusMode.auto);
        await _cameraController!.setExposureMode(ExposureMode.auto);

        if (mounted) {
          setState(() => _isInitialized = true);
        }
      }
    } catch (e) {
      debugPrint('Error initializing camera: $e');
      if (mounted) setState(() => _messageBar = 'Camera error. Try again.');
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _cameraController?.dispose();
    super.dispose();
  }

  String _stepTitle(_AngleStep s) {
    switch (s) {
      case _AngleStep.front:
        return 'Stand in Front View';
      case _AngleStep.side:
        return 'Stand in Side View';
      case _AngleStep.back:
        return 'Stand in Back View';
    }
  }

  Future<void> _validateAndAdvance(File imageFile) async {
    try {
      setState(() {
        _isProcessing = true;
        _messageBar = 'Validating pose...';
      });

      final resp = await ApiService.validatePose(imageFile);
      final bool poseOk = (resp is Map && (resp['pose_ok'] == true || resp['pose_ok'] == 'true'));
      final String msg = (resp is Map && resp['message'] is String) ? resp['message'] as String : '';

      if (!poseOk) {
        setState(() {
          _isProcessing = false;
          _messageBar = msg.isNotEmpty ? msg : 'Pose not valid. Please adjust.';
        });
        return; // do not advance
      }

      // Save this angle
      _capturedPaths[_currentIndex] = imageFile.path;

      setState(() {
        _messageBar = 'Pose OK';
        _isProcessing = false;
        if (_currentIndex < _steps.length - 1) {
          _currentIndex += 1;
        } else {
          // All done: navigate to processing and upload 3 angles
          _goToProcessingForThreeAngles();
        }
      });
    } catch (e) {
      setState(() {
        _isProcessing = false;
        _messageBar = 'Validation failed. Check network.';
      });
    }
  }

  void _goToProcessingForThreeAngles() {
    // Pass the three saved image paths to ProcessingScreen which will perform the upload
    if (!mounted) return;
    Navigator.pushNamed(context, '/processing', arguments: {
      'mode': 'three-angles',
      'paths': _capturedPaths,
    });
  }

  Future<void> _takePicture() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;
    try {
      setState(() => _isProcessing = true);
      await _cameraController!.setFlashMode(FlashMode.auto);
      final XFile image = await _cameraController!.takePicture();
      final File imageFile = File(image.path);
      await _validateAndAdvance(imageFile);
    } catch (e) {
      debugPrint('Error taking picture: $e');
      setState(() => _isProcessing = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to capture image. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _onCapturePressed() {
    if (_isProcessing) return;
    if (_timerDelay > 0) {
      _startCountdown();
    } else {
      _takePicture();
    }
  }

  void _startCountdown() {
    setState(() => _countdown = _timerDelay);
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _countdown -= 1);
      if (_countdown <= 0) {
        timer.cancel();
        _countdownTimer = null;
        _takePicture();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final step = _steps[_currentIndex];
    return Scaffold(
      backgroundColor: AppTheme.black,
      body: Stack(
        children: [
          // Camera Preview
          if (_isInitialized && _cameraController != null)
            SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _cameraController!.value.previewSize?.height ?? MediaQuery.of(context).size.width,
                  height: _cameraController!.value.previewSize?.width ?? MediaQuery.of(context).size.height,
                  child: CameraPreview(_cameraController!),
                ),
              ),
            )
          else
            Container(
              color: AppTheme.black,
              child: const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryBlue),
              ),
            ),

          // Silhouette Overlay (reuse simple painter)
          Center(
            child: CustomPaint(
              size: Size(MediaQuery.of(context).size.width * 0.6,
                  MediaQuery.of(context).size.height * 0.7),
              painter: _SilhouettePainter(),
            ),
          ),

          // Top UI: Close / Switch + Message bar + Instruction
          SafeArea(
            child: Column(
              children: [
                // Top bar (close + switch)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.spacingL,
                    vertical: AppConstants.spacingS,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close, color: AppTheme.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const Spacer(),
                      if (_cameras != null && _cameras!.length > 1)
                        IconButton(
                          icon: const Icon(Icons.flip_camera_ios, color: AppTheme.white),
                          onPressed: () async {
                            final current = _cameraController?.description;
                            final next = _cameras!.firstWhere(
                              (c) => c != current,
                              orElse: () => _cameras![0],
                            );
                            await _cameraController?.dispose();
                            _cameraController = CameraController(
                              next,
                              ResolutionPreset.high,
                              enableAudio: false,
                            );
                            await _cameraController!.initialize();
                            setState(() => _isInitialized = true);
                          },
                        ),
                    ],
                  ),
                ),

                // Message bar (top center)
                if (_messageBar.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: AppConstants.spacingL),
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppConstants.spacingL, vertical: AppConstants.spacingS),
                    decoration: BoxDecoration(
                      color: AppTheme.warmYellow.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(AppConstants.radiusM),
                    ),
                    child: Text(
                      _messageBar,
                      style: AppTheme.bodyMedium.copyWith(color: AppTheme.black),
                      textAlign: TextAlign.center,
                    ),
                  ),

                const SizedBox(height: AppConstants.spacingM),

                // Instruction chip (same style idea)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.spacingL,
                    vertical: AppConstants.spacingM,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBlue,
                    borderRadius: BorderRadius.circular(AppConstants.radiusM),
                  ),
                  child: Text(
                    _stepTitle(step),
                    style: AppTheme.h3.copyWith(color: AppTheme.white),
                  ),
                ),
              ],
            ),
          ),

          // Bottom Controls (timer chips + shutter + distance)
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppConstants.spacingXL),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [AppTheme.black.withOpacity(0.8), Colors.transparent],
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _timerChip(0),
                      const SizedBox(width: AppConstants.spacingS),
                      _timerChip(3),
                      const SizedBox(width: AppConstants.spacingS),
                      _timerChip(5),
                      const SizedBox(width: AppConstants.spacingS),
                      _timerChip(10),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spacingM),
                  // Shutter button (same style)
                  GestureDetector(
                    onTap: _isProcessing ? null : _onCapturePressed,
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.white, width: 4),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Container(
                          decoration: BoxDecoration(
                            color: _isProcessing
                                ? AppTheme.white.withOpacity(0.5)
                                : AppTheme.warmYellow,
                            shape: BoxShape.circle,
                          ),
                          child: _isProcessing
                              ? const Center(
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppTheme.primaryBlue,
                                  ),
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppConstants.spacingL),
                  // Distance indicator placeholder
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.straighten, color: AppTheme.success, size: AppConstants.iconM),
                      const SizedBox(width: AppConstants.spacingS),
                      Text('Distance: Good', style: AppTheme.bodyMedium.copyWith(color: AppTheme.success)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _timerChip(int seconds) {
    final selected = _timerDelay == seconds;
    return GestureDetector(
      onTap: () => setState(() => _timerDelay = seconds),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryBlue : AppTheme.white.withOpacity(0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? AppTheme.primaryBlue : Colors.transparent),
        ),
        child: Text('${seconds}s', style: AppTheme.bodyMedium.copyWith(color: AppTheme.white)),
      ),
    );
  }
}

class _SilhouettePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.white.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    // Head
    canvas.drawCircle(Offset(size.width / 2, size.height * 0.15), size.width * 0.1, paint);

    // Body line
    final path = Path();
    path.moveTo(size.width / 2, size.height * 0.25);
    path.lineTo(size.width / 2, size.height * 0.6);

    // Arms
    path.moveTo(size.width * 0.3, size.height * 0.3);
    path.lineTo(size.width * 0.7, size.height * 0.3);

    // Legs
    path.moveTo(size.width / 2, size.height * 0.6);
    path.lineTo(size.width * 0.4, size.height * 0.95);
    path.moveTo(size.width / 2, size.height * 0.6);
    path.lineTo(size.width * 0.6, size.height * 0.95);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
