// lib/screens/processing_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/scale_service.dart';
import '../core/theme/app_theme.dart';

import 'body_measurement_screen.dart';

class ProcessingScreen extends StatefulWidget {
  final dynamic args;

  const ProcessingScreen({super.key, this.args});

  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen> {
  String msg = "Processing...";
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _process());
  }

  Future<void> _process() async {
    try {
      setState(() => msg = "Preparing data...");

      final args = widget.args ?? ModalRoute.of(context)?.settings.arguments;
      final double scale = ScaleService.instance.mmPerPixel ?? 0.0;

      // -------------------------------------------------------------
      // 1️⃣ TWO-ANGLE MODE (FRONT + SIDE + HEIGHT)
      // -------------------------------------------------------------
      if (args is Map && args["mode"] == "two-angles") {
        setState(() => msg = "Processing 2-angle measurement...");

        final String frontPath = args["front"];
        final String sidePath = args["side"];
        final double height = (args["height"] as num?)?.toDouble() ?? 0.0;
        final String heightUnit = args["height_unit"] ?? "cm";

        final File front = File(frontPath);
        final File side = File(sidePath);

        setState(() => msg = "Uploading front & side images...");

        // FIXED: Correct API function with correct fields
        final response = await ApiService.uploadTwoAngles(
          front: front,
          side: side,
          height: height,
          heightUnit: heightUnit,
        );

        if (response == null) {
          setState(() { msg = "No response from server.\nCheck your connection and try again."; _hasError = true; });
          return;
        }

        final measurements =
            Map<String, dynamic>.from(response["fused_measurements"] ?? {});
        final confidences =
            Map<String, dynamic>.from(response["fused_confidences"] ?? {});

        // Always show the user's entered height – backend echoes it but can
        // return 0 if scale estimation fails or an exception is swallowed.
        if (height > 0) {
          measurements["height_cm"] = height;
        }

        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => BodyMeasurementScreen(
              measurements: measurements,
              confidences: confidences,
            ),
          ),
        );
        return;
      }

      // -------------------------------------------------------------
      // 2️⃣ THREE-ANGLE MODE
      // -------------------------------------------------------------
      if (args is Map && args["mode"] == "three-angles") {
        final List<dynamic> paths = args["paths"] ?? [];

        if (paths.length < 3) {
          setState(() => msg = "Missing required photos.");
          return;
        }

        setState(() => msg = "Uploading 3 angles...");

        final response = await ApiService.uploadThreeAngles(
          File(paths[0]),
          File(paths[1]),
          File(paths[2]),
          scale,
        );

        final measurements =
            Map<String, dynamic>.from(response["fused_measurements"] ?? {});
        final confidences =
            Map<String, dynamic>.from(response["fused_confidences"] ?? {});

        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => BodyMeasurementScreen(
              measurements: measurements,
              confidences: confidences,
            ),
          ),
        );
        return;
      }

      // -------------------------------------------------------------
      // 3️⃣ SINGLE-IMAGE MODE
      // -------------------------------------------------------------
      String? imagePath;

      if (args is String) {
        imagePath = args;
      } else if (args is Map && args["imagePath"] is String) {
        imagePath = args["imagePath"];
      }

      if (imagePath == null) {
        setState(() => msg = "No image provided.");
        return;
      }

      setState(() => msg = "Uploading image...");

      final response = await ApiService.instance.processBodyMeasurement(
        imageFile: File(imagePath),
        scaleMmPerPixel: scale,
      );

      final measurements =
          Map<String, dynamic>.from(response["measurements"] ?? {});
      final confidences =
          Map<String, dynamic>.from(response["confidences"] ?? {});

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => BodyMeasurementScreen(
            measurements: measurements,
            confidences: confidences,
          ),
        ),
      );
    } catch (e) {
      setState(() {
        msg = e.toString().contains('SocketException') || e.toString().contains('Connection')
            ? "Can't reach server.\nCheck your internet connection."
            : "Something went wrong.\nPlease try again.";
        _hasError = true;
      });
      debugPrint('[Processing] error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryBlue.withValues(alpha: 0.05),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: _hasError ? _buildError() : _buildLoading(),
          ),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(color: AppTheme.primaryBlue),
        const SizedBox(height: 24),
        Text(msg, style: AppTheme.h2, textAlign: TextAlign.center),
      ],
    );
  }

  Widget _buildError() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.error_outline, size: 56, color: Colors.redAccent),
        const SizedBox(height: 20),
        Text(msg,
            style: AppTheme.bodyLarge.copyWith(color: Colors.redAccent),
            textAlign: TextAlign.center),
        const SizedBox(height: 32),
        ElevatedButton.icon(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
          label: const Text('Go Back & Retry'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryBlue,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          ),
        ),
      ],
    );
  }
}
