import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/app_constants.dart';
import '../models/measurement_model.dart';
import '../providers/measurement_provider.dart';
import '../widgets/custom_button.dart';

class OcrReviewScreen extends StatefulWidget {
  const OcrReviewScreen({super.key});

  @override
  State<OcrReviewScreen> createState() => _OcrReviewScreenState();
}

class _OcrReviewScreenState extends State<OcrReviewScreen> {
  final _formKey = GlobalKey<FormState>();
  final List<OcrMeasurement> _measurements = [];

  @override
  void initState() {
    super.initState();
    _measurements.addAll([
      OcrMeasurement(
        name: 'Chest',
        scannedValue: '98',
        controller: TextEditingController(text: '98.5'),
      ),
      OcrMeasurement(
        name: 'Waist',
        scannedValue: '82',
        controller: TextEditingController(text: '82.0'),
      ),
      OcrMeasurement(
        name: 'Hips',
        scannedValue: '95',
        controller: TextEditingController(text: '95.3'),
      ),
      OcrMeasurement(
        name: 'Shoulder',
        scannedValue: '45',
        controller: TextEditingController(text: '45.2'),
      ),
      OcrMeasurement(
        name: 'Sleeve',
        scannedValue: '60',
        controller: TextEditingController(text: '60.5'),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Review OCR Results'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppConstants.spacingXL),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Verify Scanned Data', style: AppTheme.h2),
                      const SizedBox(height: AppConstants.spacingS),
                      Text(
                        'Review and correct any errors in the scanned measurements',
                        style: AppTheme.bodyMedium,
                      ),
                      const SizedBox(height: AppConstants.spacingXL),

                      // Info Card
                      Container(
                        padding: const EdgeInsets.all(AppConstants.spacingL),
                        decoration: BoxDecoration(
                          color: AppTheme.warmYellow.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusM,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline,
                              color: AppTheme.warning,
                            ),
                            const SizedBox(width: AppConstants.spacingM),
                            Expanded(
                              child: Text(
                                'Please verify all values before saving',
                                style: AppTheme.bodyMedium.copyWith(
                                  color: AppTheme.textDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingXL),

                      // Comparison Table
                      Container(
                        decoration: BoxDecoration(
                          color: AppTheme.white,
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusL,
                          ),
                          boxShadow: AppTheme.cardShadow,
                        ),
                        child: Column(
                          children: [
                            // Header
                            Container(
                              padding: const EdgeInsets.all(
                                AppConstants.spacingL,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryBlue,
                                borderRadius: BorderRadius.only(
                                  topLeft: Radius.circular(
                                    AppConstants.radiusL,
                                  ),
                                  topRight: Radius.circular(
                                    AppConstants.radiusL,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Measurement',
                                      style: AppTheme.bodyLarge.copyWith(
                                        color: AppTheme.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      'Scanned',
                                      style: AppTheme.bodyMedium.copyWith(
                                        color: AppTheme.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      'Corrected',
                                      style: AppTheme.bodyMedium.copyWith(
                                        color: AppTheme.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Rows
                            ..._measurements.map((measurement) {
                              return Container(
                                padding: const EdgeInsets.all(
                                  AppConstants.spacingL,
                                ),
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: AppTheme.accentLightGray,
                                      width: 1,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        measurement.name,
                                        style: AppTheme.bodyLarge,
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        measurement.scannedValue,
                                        style: AppTheme.bodyMedium.copyWith(
                                          color: AppTheme.textGray,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                    Expanded(
                                      child: SizedBox(
                                        height: 40,
                                        child: TextFormField(
                                          controller: measurement.controller,
                                          keyboardType: TextInputType.number,
                                          textAlign: TextAlign.center,
                                          style: AppTheme.bodyMedium,
                                          decoration: InputDecoration(
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                              horizontal: AppConstants.spacingS,
                                            ),
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                AppConstants.radiusS,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Bottom Actions
            Container(
              padding: const EdgeInsets.all(AppConstants.spacingXL),
              decoration: BoxDecoration(
                color: AppTheme.white,
                boxShadow: AppTheme.cardShadow,
              ),
              child: Column(
                children: [
                  PrimaryButton(
                    text: 'Save Measurements',
                    icon: Icons.save,
                    onPressed: _saveMeasurements,
                  ),
                  const SizedBox(height: AppConstants.spacingM),
                  SecondaryButton(
                    text: 'Rescan',
                    icon: Icons.refresh,
                    onPressed: () {
                      Navigator.pop(context);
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

  Future<void> _saveMeasurements() async {
    final Map<String, String> fieldKeyMap = {
      'Chest': 'chest',
      'Waist': 'waist',
      'Hips': 'hips',
      'Shoulder': 'shoulder',
      'Sleeve': 'sleeve',
    };

    final Map<String, MeasurementValue> measurements = {};
    for (final m in _measurements) {
      final key = fieldKeyMap[m.name] ?? m.name.toLowerCase();
      final value = double.tryParse(m.controller.text.trim());
      if (value != null) {
        measurements[key] = MeasurementValue(value: value, unit: 'cm');
      }
    }

    if (measurements.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No valid measurements to save')),
      );
      return;
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You must be logged in to save')),
      );
      return;
    }

    final success =
        await context.read<MeasurementProvider>().saveManualMeasurement(
              userId: uid,
              gender: 'unspecified',
              measurements: measurements,
              source: MeasurementSource.ocr,
            );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('OCR measurements saved!'),
          backgroundColor: AppTheme.success,
        ),
      );
      Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
    } else {
      final err = context.read<MeasurementProvider>().error ?? 'Failed to save';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppTheme.error),
      );
      context.read<MeasurementProvider>().clearError();
    }
  }

  @override
  void dispose() {
    for (var measurement in _measurements) {
      measurement.controller.dispose();
    }
    super.dispose();
  }
}

class OcrMeasurement {
  final String name;
  final String scannedValue;
  final TextEditingController controller;

  OcrMeasurement({
    required this.name,
    required this.scannedValue,
    required this.controller,
  });
}
