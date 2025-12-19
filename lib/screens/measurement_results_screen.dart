import 'package:flutter/material.dart';
import 'dart:io';
import '../core/theme/app_theme.dart';
import '../core/constants/app_constants.dart';
import '../widgets/custom_button.dart';

class MeasurementResultsScreen extends StatelessWidget {
  final dynamic result; // <-- NEW: data coming from main.dart

  const MeasurementResultsScreen({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    // FIXED: Extract arguments from "result"
    final File? capturedImage = result?['image'] as File?;
    final double? mmPerPixel = result?['mmPerPixel']?.toDouble();
    final Map<String, dynamic>? apiResult =
        result?['apiResult'] as Map<String, dynamic>?;

    final measurements =
        apiResult != null ? _fromApiResult(apiResult) : _getMockMeasurements();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Measurement Results'),
        actions: [
          IconButton(icon: const Icon(Icons.share), onPressed: () {}),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: () {
              Navigator.pushNamed(context, '/pdf-preview');
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppConstants.spacingXL),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Captured Photo
                    if (capturedImage != null) ...[
                      Container(
                        height: 250,
                        decoration: BoxDecoration(
                          borderRadius:
                              BorderRadius.circular(AppConstants.radiusL),
                          boxShadow: AppTheme.cardShadow,
                        ),
                        child: ClipRRect(
                          borderRadius:
                              BorderRadius.circular(AppConstants.radiusL),
                          child: Image.file(
                            capturedImage,
                            fit: BoxFit.cover,
                            width: double.infinity,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingXL),
                    ],

                    // Success Message
                    Container(
                      padding: const EdgeInsets.all(AppConstants.spacingL),
                      decoration: BoxDecoration(
                        color: AppTheme.success.withOpacity(0.1),
                        borderRadius:
                            BorderRadius.circular(AppConstants.radiusM),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle,
                              color: AppTheme.success,
                              size: AppConstants.iconL),
                          const SizedBox(width: AppConstants.spacingM),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Measurements Complete!',
                                    style: AppTheme.h3.copyWith(
                                      color: AppTheme.success,
                                    )),
                                Text(
                                  mmPerPixel != null
                                      ? 'Scale: ${mmPerPixel.toStringAsFixed(4)} mm/px — Review and edit if needed'
                                      : 'Review and edit if needed',
                                  style: AppTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingXL),

                    // Captured photos placeholder
                    Text('Captured Photos', style: AppTheme.h2),
                    const SizedBox(height: AppConstants.spacingL),
                    SizedBox(
                      height: 100,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: 3,
                        itemBuilder: (context, index) {
                          return Container(
                            width: 80,
                            margin: const EdgeInsets.only(
                                right: AppConstants.spacingM),
                            decoration: BoxDecoration(
                              color:
                                  AppTheme.secondaryCoolMint.withOpacity(0.3),
                              borderRadius:
                                  BorderRadius.circular(AppConstants.radiusM),
                            ),
                            child: const Icon(
                              Icons.person,
                              size: AppConstants.iconL,
                              color: AppTheme.primaryBlue,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingXL),

                    // Show measurements
                    Text('Your Measurements', style: AppTheme.h2),
                    const SizedBox(height: AppConstants.spacingL),

                    ...measurements.map((m) {
                      return Padding(
                        padding:
                            const EdgeInsets.only(bottom: AppConstants.spacingM),
                        child: _MeasurementCard(measurement: m),
                      );
                    }).toList(),
                  ],
                ),
              ),
            ),

            // Bottom buttons
            Container(
              padding: const EdgeInsets.all(AppConstants.spacingXL),
              decoration: BoxDecoration(
                color: AppTheme.white,
                boxShadow: AppTheme.cardShadow,
              ),
              child: Column(
                children: [
                  PrimaryButton(
                    text: 'View Detailed Report',
                    icon: Icons.list_alt,
                    onPressed: () {
                      Navigator.pushNamed(
                        context,
                        '/detailed-measurements',
                        arguments: result, // pass data
                      );
                    },
                  ),
                  const SizedBox(height: AppConstants.spacingM),
                  SecondaryButton(
                    text: 'Done',
                    onPressed: () {
                      Navigator.pushNamedAndRemoveUntil(
                        context,
                        '/home',
                        (route) => false,
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // API measurements
  List<Measurement> _fromApiResult(Map<String, dynamic> api) {
    final Map<String, dynamic> m =
        Map<String, dynamic>.from(api['measurements'] ?? {});
    final Map<String, dynamic> conf =
        Map<String, dynamic>.from(api['confidences'] ?? {});

    final List<Measurement> list = [];
    m.forEach((k, v) {
      final double? val = (v is num) ? v.toDouble() : null;
      final double confVal =
          conf[k]?.toDouble() ?? conf['overall_confidence']?.toDouble() ?? 0.0;

      list.add(Measurement(
        name: _labelForKey(k),
        value: val?.toStringAsFixed(2) ?? '-',
        unit: 'cm',
        confidence: confVal,
      ));
    });
    return list;
  }

  String _labelForKey(String k) {
    switch (k) {
      case 'shoulder_cm':
        return 'Shoulder';
      case 'chest_cm':
        return 'Chest';
      case 'waist_cm':
        return 'Waist';
      case 'hip_cm':
      case 'hips_cm':
        return 'Hips';
      case 'arm_length_cm':
      case 'arm_cm':
        return 'Arm';
      case 'leg_length_cm':
      case 'leg_cm':
        return 'Leg';
      case 'height_cm':
        return 'Height';
      default:
        return k.replaceAll('_', ' ').toUpperCase();
    }
  }

  // Mock values when backend missing
  List<Measurement> _getMockMeasurements() {
    return [
      Measurement(name: 'Chest', value: '98.5', unit: 'cm', confidence: 0.95),
      Measurement(name: 'Waist', value: '82.0', unit: 'cm', confidence: 0.92),
      Measurement(name: 'Hips', value: '95.3', unit: 'cm', confidence: 0.94),
      Measurement(name: 'Shoulder', value: '45.2', unit: 'cm', confidence: 0.88),
      Measurement(name: 'Sleeve', value: '60.5', unit: 'cm', confidence: 0.90),
      Measurement(name: 'Neck', value: '38.0', unit: 'cm', confidence: 0.93),
    ];
  }
}

class _MeasurementCard extends StatelessWidget {
  final Measurement measurement;

  const _MeasurementCard({required this.measurement});

  @override
  Widget build(BuildContext context) {
    final isLow = measurement.confidence < 0.9;

    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingL),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
        border: Border.all(
          color: isLow ? AppTheme.warmYellow : AppTheme.accentLightGray,
          width: isLow ? 2 : 1,
        ),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(measurement.name, style: AppTheme.h3),
                const SizedBox(height: AppConstants.spacingXS),
                Row(
                  children: [
                    Text(
                      '${measurement.value} ${measurement.unit}',
                      style: AppTheme.bodyLarge.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryBlue,
                      ),
                    ),
                    const SizedBox(width: AppConstants.spacingS),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppConstants.spacingS, vertical: 2),
                      decoration: BoxDecoration(
                        color: isLow
                            ? AppTheme.warmYellow.withOpacity(0.2)
                            : AppTheme.success.withOpacity(0.2),
                        borderRadius:
                            BorderRadius.circular(AppConstants.radiusS),
                      ),
                      child: Text(
                        '${(measurement.confidence * 100).toInt()}%',
                        style: AppTheme.bodySmall.copyWith(
                          color:
                              isLow ? AppTheme.warning : AppTheme.success,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          IconButton(
            icon: const Icon(Icons.edit, color: AppTheme.primaryBlue),
            onPressed: () {},
          )
        ],
      ),
    );
  }
}

class Measurement {
  final String name;  
  final String value;
  final String unit;
  final double confidence;

  Measurement({
    required this.name,
    required this.value,
    required this.unit,
    required this.confidence,
  });
}
