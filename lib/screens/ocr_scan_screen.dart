import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../core/theme/app_theme.dart';
import '../core/constants/app_constants.dart';
import '../widgets/custom_button.dart';

class OcrScanScreen extends StatefulWidget {
  const OcrScanScreen({super.key});

  @override
  State<OcrScanScreen> createState() => _OcrScanScreenState();
}

class _OcrScanScreenState extends State<OcrScanScreen> {
  File? _imageFile;
  final ImagePicker _picker = ImagePicker();

  Future<void> _takePicture() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );

      if (photo != null) {
        setState(() {
          _imageFile = File(photo.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() {
          _imageFile = File(image.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _processImage() {
    if (_imageFile != null) {
      Navigator.pushNamed(
        context,
        '/ocr-review',
        arguments: {'image': _imageFile},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('OCR Scan'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingXL),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Scan Measurement Sheet', style: AppTheme.h2),
              const SizedBox(height: AppConstants.spacingS),
              Text(
                'Take a photo or upload an image of your measurement sheet',
                style: AppTheme.bodyMedium,
              ),
              const SizedBox(height: AppConstants.spacingXXL),

              // Upload Area
              Expanded(
                child: Center(
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppTheme.white,
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusL,
                      ),
                      border: Border.all(
                        color: AppTheme.primaryBlue.withOpacity(0.3),
                        width: 2,
                        style: BorderStyle.solid,
                      ),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: _imageFile != null
                        ? _buildImagePreview()
                        : _buildUploadPrompt(),
                  ),
                ),
              ),

              const SizedBox(height: AppConstants.spacingXXL),

              // Action Buttons
              if (_imageFile == null) ...[
                PrimaryButton(
                  text: 'Take Photo',
                  icon: Icons.camera_alt,
                  onPressed: _takePicture,
                ),
                const SizedBox(height: AppConstants.spacingM),
                SecondaryButton(
                  text: 'Choose from Gallery',
                  icon: Icons.photo_library,
                  onPressed: _pickImage,
                ),
              ] else ...[
                PrimaryButton(
                  text: 'Scan Measurements',
                  icon: Icons.document_scanner,
                  onPressed: _processImage,
                ),
                const SizedBox(height: AppConstants.spacingM),
                SecondaryButton(
                  text: 'Retake Photo',
                  icon: Icons.refresh,
                  onPressed: () {
                    setState(() {
                      _imageFile = null;
                    });
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUploadPrompt() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: AppTheme.secondaryCoolMint.withOpacity(0.3),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.cloud_upload,
            size: 50,
            color: AppTheme.primaryBlue,
          ),
        ),
        const SizedBox(height: AppConstants.spacingXL),
        Text(
          'No Image Selected',
          style: AppTheme.h3,
        ),
        const SizedBox(height: AppConstants.spacingS),
        Text(
          'Take a photo or choose from gallery',
          style: AppTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildImagePreview() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: double.infinity,
          height: 300,
          margin: const EdgeInsets.all(AppConstants.spacingL),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppConstants.radiusM),
          ),
          child: _imageFile != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(AppConstants.radiusM),
                  child: Image.file(
                    _imageFile!,
                    fit: BoxFit.cover,
                  ),
                )
              : Icon(
                  Icons.image,
                  size: 80,
                  color: AppTheme.primaryBlue,
                ),
        ),
        Text(
          'Image Ready to Scan',
          style: AppTheme.bodyLarge.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
