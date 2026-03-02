// lib/screens/guided_capture_screen.dart

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';

import '../core/theme/app_theme.dart';
import 'height_input_screen.dart';

class GuidedCaptureScreen extends StatefulWidget {
  const GuidedCaptureScreen({super.key});

  @override
  State<GuidedCaptureScreen> createState() => _GuidedCaptureScreenState();
}

class _GuidedCaptureScreenState extends State<GuidedCaptureScreen> {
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

  @override
  void initState() {
    super.initState();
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

      if (mounted) setState(() => ready = true);
    } catch (e) {
      debugPrint("Camera init error: $e");
    }
  }

  Future<void> switchCamera() async {
    if (_cams == null || _cams!.isEmpty) return;

    setState(() => ready = false);
    activeCameraIndex = (activeCameraIndex + 1) % _cams!.length;

    await _camera?.dispose();
    await initCamera();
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
    } catch (e) {
      debugPrint("Gallery picker error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Failed to pick image: $e"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _takePicture() async {
    if (!ready || _camera == null) return;

    setState(() => processing = true);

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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text("Capture failed: $e"), backgroundColor: Colors.red),
      );
    }

    setState(() {
      processing = false;
      countdown = 0;
    });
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

    Navigator.pushNamed(context, "/processing", arguments: passArgs);
  }

  @override
  void dispose() {
    timer?.cancel();
    _camera?.dispose();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          _cameraPreview(),
          if (countdown > 0)
            Center(
              child: Text(
                "$countdown",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 70,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          SafeArea(
            child: Column(
              children: [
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
                const Spacer(),
                _controls(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
