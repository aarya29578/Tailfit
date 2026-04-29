// lib/screens/guided_capture_screen.dart

import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import '../core/theme/app_theme.dart';
import '../widgets/pose_overlay.dart';
import 'height_input_screen.dart';

class GuidedCaptureScreen extends StatefulWidget {
  const GuidedCaptureScreen({super.key});

  @override
  State<GuidedCaptureScreen> createState() => _GuidedCaptureScreenState();
}

class _GuidedCaptureScreenState extends State<GuidedCaptureScreen>
    with TickerProviderStateMixin {
  CameraController? _camera;
  List<CameraDescription>? _cams;
  bool ready = false;
  bool processing = false;

  int delay = 0;
  int countdown = 0;
  Timer? timer;

  int activeCameraIndex = 0;

  String? frontPath;
  String? sidePath;

  bool capturingFront = true;

  // ── Pose detection ──────────────────────────────────────────────────────
  PoseDetector? _poseDetector;
  AlignmentResult _alignmentResult =
      const AlignmentResult(state: AlignmentState.none, score: 0);
  bool _streamActive = false;
  bool _processingFrame = false;

  // Pulse animation for "good" alignment
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  // Auto-capture: triggered after 1.5 s of good alignment
  Timer? _goodTimer;
  bool _goodHeld = false;

  @override
  void initState() {
    super.initState();

    _poseDetector = PoseDetector(
      options: PoseDetectorOptions(
        mode: PoseDetectionMode.stream,
        model: PoseDetectionModel.accurate,
      ),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.65, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    initCamera();
  }

  Future<void> initCamera() async {
    try {
      _cams = await availableCameras();
      if (_cams == null || _cams!.isEmpty) return;

      if (activeCameraIndex >= _cams!.length) activeCameraIndex = 0;

      _camera = CameraController(
        _cams![activeCameraIndex],
        ResolutionPreset.high,
        enableAudio: false,
      );

      await _camera!.initialize();

      if (mounted) {
        setState(() => ready = true);
        _startStream();
      }
    } catch (e) {
      debugPrint("Camera init error: $e");
    }
  }

  Future<void> switchCamera() async {
    if (_cams == null || _cams!.isEmpty) return;

    setState(() => ready = false);
    await _stopStream();
    activeCameraIndex = (activeCameraIndex + 1) % _cams!.length;

    await _camera?.dispose();
    await initCamera();
  }

  // ── Stream helpers ──────────────────────────────────────────────────────

  void _startStream() {
    if (_streamActive || _camera == null || !_camera!.value.isInitialized) return;
    _streamActive = true;
    _camera!.startImageStream(_onCameraImage);
  }

  Future<void> _stopStream() async {
    if (!_streamActive || _camera == null) return;
    _streamActive = false;
    try {
      await _camera!.stopImageStream();
    } catch (_) {}
  }

  void _onCameraImage(CameraImage image) {
    if (_processingFrame || _poseDetector == null) return;
    _processingFrame = true;

    final WriteBuffer allBytes = WriteBuffer();
    for (final plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    final desc = _cams![activeCameraIndex];
    InputImageRotation rotation;
    switch (desc.sensorOrientation) {
      case 90:
        rotation = InputImageRotation.rotation90deg;
        break;
      case 180:
        rotation = InputImageRotation.rotation180deg;
        break;
      case 270:
        rotation = InputImageRotation.rotation270deg;
        break;
      default:
        rotation = InputImageRotation.rotation0deg;
    }

    final inputImage = InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: InputImageFormat.nv21,
        bytesPerRow: image.planes[0].bytesPerRow,
      ),
    );

    _poseDetector!.processImage(inputImage).then((poses) {
      if (!mounted) {
        _processingFrame = false;
        return;
      }
      final pose = poses.isNotEmpty ? poses.first : null;
      AlignmentResult result =
          const AlignmentResult(state: AlignmentState.none, score: 0);

      if (pose != null) {
        final isFront =
            desc.lensDirection == CameraLensDirection.front;
        // We need the rendered canvas size; use the screen size as proxy.
        final sz = MediaQuery.of(context).size;
        result = AlignmentCalculator.calculate(
          pose: pose,
          canvasSize: sz,
          imageSize: Size(image.width.toDouble(), image.height.toDouble()),
          isFrontCamera: isFront,
          isCapturingFront: capturingFront,
        );
      }

      setState(() {
        _alignmentResult = result;
      });

      _updateGoodTimer(result.state);
      _processingFrame = false;
    }).catchError((_) {
      _processingFrame = false;
    });
  }

  void _updateGoodTimer(AlignmentState state) {
    if (state == AlignmentState.good && !_goodHeld) {
      _goodHeld = true;
      _goodTimer?.cancel();
      _goodTimer = Timer(const Duration(milliseconds: 1500), () {
        if (_alignmentResult.state == AlignmentState.good &&
            !processing &&
            countdown <= 0 &&
            mounted) {
          pressCapture();
        }
        _goodHeld = false;
      });
    } else if (state != AlignmentState.good) {
      _goodTimer?.cancel();
      _goodHeld = false;
    }
  }

  void startTimer() {
    countdown = delay;
    timer?.cancel();

    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => countdown--);
      if (countdown <= 0) {
        t.cancel();
        _takePicture();
      }
    });
  }

  void pressCapture() {
    if (processing) return;
    delay > 0 ? startTimer() : _takePicture();
  }

  Future<void> _pickFromGallery() async {
    if (processing) return;

    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);

      if (image != null) {
        final file = File(image.path);

        setState(() {
          if (capturingFront) {
            frontPath = file.path;
            capturingFront = false;
          } else {
            sidePath = file.path;
          }
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(capturingFront
                  ? "Front photo selected"
                  : "Side photo selected"),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint("Gallery picker error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed to pick image: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _takePicture() async {
    if (!ready || _camera == null) return;

    setState(() => processing = true);

    // Pause stream so takePicture() doesn't conflict
    await _stopStream();

    try {
      final XFile raw = await _camera!.takePicture();
      final file = File(raw.path);

      if (capturingFront) {
        frontPath = file.path;
        capturingFront = false;
      } else {
        sidePath = file.path;
      }
    } catch (e) {
      debugPrint("Capture error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text("Capture failed: $e"), backgroundColor: Colors.red),
        );
      }
    }

    setState(() {
      processing = false;
      countdown = 0;
    });

    // Restart stream after capture (unless both photos done)
    if (frontPath == null || sidePath == null) {
      _startStream();
    }
  }

  void retake(String which) {
    if (which == "front") {
      frontPath = null;
      capturingFront = true;
    } else {
      sidePath = null;
      capturingFront = false;
    }
    setState(() {});
  }

  Future<void> onNext() async {
    if (frontPath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Capture your FRONT photo.")));
      return;
    }

    if (sidePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Capture your SIDE photo.")));
      return;
    }

    double? height;
    String heightUnit = "cm";

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map && args["height_cm"] != null) {
      height = (args["height_cm"] as num).toDouble();
      heightUnit = "cm";
    } else {
      final result = await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const HeightInputScreen()),
      );

      if (result == null || result is! Map) return;

      height = (result["height"] as num).toDouble();
      heightUnit = result["unit"] ?? "cm";
    }

    /// FINAL ARGUMENTS SENT TO ProcessingScreen.dart
    final passArgs = {
      "mode": "two-angles",
      "front": frontPath,
      "side": sidePath,
      "height": height,
      "height_unit": heightUnit,
    };

    if (!mounted) return;
    Navigator.pushNamed(context, "/processing", arguments: passArgs);
  }

  @override
  void dispose() {
    timer?.cancel();
    _goodTimer?.cancel();
    _stopStream().then((_) => _camera?.dispose());
    _poseDetector?.close();
    _pulseController.dispose();
    super.dispose();
  }

  Widget _cameraPreview() {
    if (!ready || _camera == null) {
      return const Center(
          child: CircularProgressIndicator(color: Colors.white));
    }

    final previewSize = _camera!.value.previewSize;
    final w = previewSize?.height ?? MediaQuery.of(context).size.width;
    final h = previewSize?.width ?? MediaQuery.of(context).size.height;

    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: w,
          height: h,
          child: CameraPreview(_camera!),
        ),
      ),
    );
  }

  Widget _previewBox(String? path, String label) {
    if (path == null) {
      return Column(
        children: [
          Container(
            width: 90,
            height: 130,
            decoration: BoxDecoration(
              color: Colors.white12,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white30),
            ),
            child:
                const Icon(Icons.photo_camera, size: 34, color: Colors.white54),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(color: Colors.white70)),
        ],
      );
    }

    return Column(
      children: [
        Stack(
          children: [
            Container(
              width: 90,
              height: 130,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                image: DecorationImage(
                  image: FileImage(File(path)),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            Positioned(
              right: 6,
              top: 6,
              child: GestureDetector(
                onTap: () => retake(label.toLowerCase()),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.black45,
                    shape: BoxShape.circle,
                  ),
                  child:
                      const Icon(Icons.refresh, size: 18, color: Colors.white),
                ),
              ),
            )
          ],
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(color: Colors.white70)),
      ],
    );
  }

  Widget _controls() {
    final label = capturingFront ? "Capture FRONT" : "Capture SIDE";

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _previewBox(frontPath, "Front"),
              Flexible(
                child: Column(
                  children: [
                    Text(
                      label,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 4,
                      children: [_chip(0), _chip(3), _chip(5), _chip(10)],
                    ),
                  ],
                ),
              ),
              _previewBox(sidePath, "Side"),
            ],
          ),
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: pressCapture,
          child: Container(
            width: 85,
            height: 85,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: Colors.white, width: 4),
            ),
            child: Center(
              child: processing
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Container(
                      width: 65,
                      height: 65,
                      decoration: const BoxDecoration(
                        color: AppTheme.warmYellow,
                        shape: BoxShape.circle,
                      ),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (frontPath != null && sidePath != null)
          ElevatedButton.icon(
            onPressed: onNext,
            icon: const Icon(Icons.arrow_forward),
            label: const Text("Next — Process"),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryBlue,
            ),
          )
        else
          const Text(
            "Capture both FRONT and SIDE full-body photos.",
            style: TextStyle(color: Colors.white70),
          ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _chip(int sec) {
    return GestureDetector(
      onTap: () => setState(() => delay = sec),
      child: Container(
        margin: const EdgeInsets.all(2),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: delay == sec ? AppTheme.primaryBlue : Colors.white24,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          "$sec s",
          style: const TextStyle(color: Colors.white, fontSize: 12),
        ),
      ),
    );
  }

  Color get _borderColor {
    switch (_alignmentResult.state) {
      case AlignmentState.good:
        return const Color(0xFF34C759);
      case AlignmentState.partial:
        return const Color(0xFFFFCC00);
      case AlignmentState.poor:
        return const Color(0xFFFF3B30);
      case AlignmentState.none:
        return Colors.white24;
    }
  }

  String get _instructionText {
    switch (_alignmentResult.state) {
      case AlignmentState.none:
        return capturingFront
            ? 'Step back · full body in frame · face camera'
            : 'Turn sideways · full body in frame';
      case AlignmentState.poor:
        return 'Move back until head & feet are visible';
      case AlignmentState.partial:
        return 'Almost — make sure feet are in frame';
      case AlignmentState.good:
        return 'Hold still…';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top bar ───────────────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.photo_library,
                          color: Colors.white, size: 28),
                      onPressed: _pickFromGallery,
                      tooltip: 'Pick from gallery',
                    ),
                    IconButton(
                      icon: const Icon(Icons.cameraswitch,
                          color: Colors.white, size: 32),
                      onPressed: switchCamera,
                    ),
                  ],
                ),
              ],
            ),

            // ── Camera area ───────────────────────────────────────────────
            Expanded(
              child: AnimatedBuilder(
                animation: _pulseAnim,
                builder: (_, child) {
                  final isGood = _alignmentResult.state == AlignmentState.good;
                  final borderWidth = isGood ? 3.0 + _pulseAnim.value * 2 : 3.0;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: _borderColor,
                        width: borderWidth,
                      ),
                    ),
                    child: child,
                  );
                },
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _cameraPreview(),

                    // Instruction pill — shows specific hint
                    Positioned(
                      top: 12,
                      left: 16,
                      right: 16,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Container(
                          key: ValueKey(_alignmentResult.hint),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: _borderColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  _alignmentResult.hint.isNotEmpty
                                      ? _alignmentResult.hint
                                      : _instructionText,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Mini silhouette thumbnail — pose reference in corner
                    Positioned(
                      bottom: 44,
                      right: 10,
                      child: Container(
                        width: 52,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.25),
                            width: 1,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SvgPicture.asset(
                              capturingFront
                                  ? 'assets/human_guide.svg'
                                  : 'assets/human_guide_side.svg',
                              height: 80,
                              colorFilter: const ColorFilter.mode(
                                Colors.white,
                                BlendMode.srcIn,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              capturingFront ? 'FRONT' : 'SIDE',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 8,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Step label — bottom centre
                    Positioned(
                      bottom: 12,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            capturingFront
                                ? 'STEP 1 OF 2 — FRONT'
                                : 'STEP 2 OF 2 — SIDE',
                            style: TextStyle(
                              color: _borderColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Countdown
                    if (countdown > 0)
                      Center(
                        child: Text(
                          '$countdown',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 80,
                            fontWeight: FontWeight.bold,
                            shadows: [
                              Shadow(blurRadius: 8, color: Colors.black),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // ── Controls ─────────────────────────────────────────────────
            _controls(),
          ],
        ),
      ),
    );
  }
}
