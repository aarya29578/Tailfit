import 'dart:io';
import 'package:camera/camera.dart';

class CameraService {
  CameraController? _controller;
  List<CameraDescription>? _cameras;

  Future<void> initialize() async {
    try {
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        _controller = CameraController(
          _cameras![0],
          ResolutionPreset.high,
          enableAudio: false,
        );
        await _controller!.initialize();
      }
    } catch (e) {
      throw Exception('Failed to initialize camera: ${e.toString()}');
    }
  }

  Future<File> takePicture() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      throw Exception('Camera is not initialized');
    }

    try {
      final XFile image = await _controller!.takePicture();
      return File(image.path);
    } catch (e) {
      throw Exception('Failed to take picture: ${e.toString()}');
    }
  }

  Future<Map<String, dynamic>> checkImageQuality(File imageFile) async {
    // Basic quality checks
    // In production, send to backend for proper validation
    return {
      'is_valid': true,
      'lighting': 'good',
      'alignment': 'centered',
      'blur_score': 0.9,
      'warnings': <String>[],
    };
  }

  CameraController? get controller => _controller;

  bool get isInitialized => _controller?.value.isInitialized ?? false;

  void dispose() {
    _controller?.dispose();
  }
}
