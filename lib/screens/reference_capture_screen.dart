import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../services/scale_service.dart';
import '../core/theme/app_theme.dart';

class ReferenceCaptureScreen extends StatefulWidget {
  const ReferenceCaptureScreen({super.key});

  @override
  State<ReferenceCaptureScreen> createState() => _ReferenceCaptureScreenState();
}

class _ReferenceCaptureScreenState extends State<ReferenceCaptureScreen> {
  bool isLoading = false;

  late String referenceType; // "card" or "a4"
  late String titleText;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final args = ModalRoute.of(context)!.settings.arguments as Map?;
    final refId = args?["referenceId"] ?? "credit_card";

    if (refId == "credit_card" || refId == "marker_card") {
      referenceType = "card";
      titleText = "Capture Reference (Card)";
    } else if (refId == "a4_paper") {
      referenceType = "a4";
      titleText = "Capture Reference (A4 Paper)";
    } else {
      referenceType = "card";
      titleText = "Capture Reference (Card)";
    }
  }

  Future<void> _captureReference() async {
    final ImagePicker picker = ImagePicker();
    final XFile? raw = await picker.pickImage(source: ImageSource.camera);

    if (raw == null) return;
    setState(() => isLoading = true);

    try {
      // Send to backend WITH reference type
      final resp = await ApiService.uploadReferenceImage(
        File(raw.path),
        referenceType: referenceType,
      );

      if (resp["scale_mm_per_pixel"] == null) {
        throw Exception("Backend did not return scale.");
      }

      // Show confirmation popup
      bool? accepted = await _showConfirmationDialog(resp);

      if (accepted == true) {
        // User tapped CONTINUE
        ScaleService.instance.mmPerPixel =
            resp["scale_mm_per_pixel"].toDouble();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Reference ($referenceType) saved.")),
        );

        Navigator.pop(context, true);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: $e"),
          backgroundColor: Colors.red,
        ),
      );
    }

    setState(() => isLoading = false);
  }

  Future<bool?> _showConfirmationDialog(Map resp) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: Text(
            "Reference Detected (${referenceType.toUpperCase()})",
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _info("Pixel Width", resp["pixel_width"]),
              _info("Pixel Height", resp["pixel_height"]),
              _info("Real Width (mm)", resp["real_width_mm"]),
              _info("Real Height (mm)", resp["real_height_mm"]),
              _info("Scale (mm/px)", resp["scale_mm_per_pixel"]),
              _info("Confidence", resp["confidence"]),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(
                "Try Again",
                style: TextStyle(color: Colors.red),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Continue"),
            ),
          ],
        );
      },
    );
  }

  Widget _info(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Text(
        "$label: ${value.toString()}",
        style: const TextStyle(fontSize: 14),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titleText)),
      body: Center(
        child: isLoading
            ? const CircularProgressIndicator()
            : ElevatedButton(
                onPressed: _captureReference,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryBlue,
                ),
                child: Text("Capture ${referenceType.toUpperCase()}"),
              ),
      ),
    );
  }
}
