import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/app_constants.dart';
import '../models/measurement_model.dart';
import '../providers/measurement_provider.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_input.dart';

class ManualEntryScreen extends StatefulWidget {
  const ManualEntryScreen({super.key});

  @override
  State<ManualEntryScreen> createState() => _ManualEntryScreenState();
}

class _ManualEntryScreenState extends State<ManualEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};
  final TextEditingController _nameController = TextEditingController();

  final List<MeasurementField> _fields = [
    MeasurementField(
        name: 'Chest',
        hint: 'Measure around fullest part',
        icon: Icons.straighten),
    MeasurementField(
        name: 'Waist',
        hint: 'Measure around natural waistline',
        icon: Icons.straighten),
    MeasurementField(
        name: 'Hips',
        hint: 'Measure around fullest part',
        icon: Icons.straighten),
    MeasurementField(
        name: 'Shoulder',
        hint: 'Measure across shoulders',
        icon: Icons.straighten),
    MeasurementField(
        name: 'Sleeve',
        hint: 'Measure from shoulder to wrist',
        icon: Icons.straighten),
    MeasurementField(
        name: 'Neck',
        hint: 'Measure around base of neck',
        icon: Icons.straighten),
    MeasurementField(
        name: 'Inseam',
        hint: 'Measure inside leg to ankle',
        icon: Icons.straighten),
    MeasurementField(
        name: 'Arm Length',
        hint: 'Measure shoulder to wrist',
        icon: Icons.straighten),
    MeasurementField(
        name: 'Leg Length',
        hint: 'Measure hip to floor',
        icon: Icons.straighten),
    MeasurementField(
        name: 'Leg Waist',
        hint: 'Measure around leg waist',
        icon: Icons.straighten),
    MeasurementField(
        name: 'Seat',
        hint: 'Measure around fullest part of seat',
        icon: Icons.straighten),
    MeasurementField(
        name: 'Thigh',
        hint: 'Measure around fullest part of thigh',
        icon: Icons.straighten),
    MeasurementField(
        name: 'Knee',
        hint: 'Measure around knee',
        icon: Icons.straighten),
    MeasurementField(
        name: 'Bottom',
        hint: 'Measure around bottom opening',
        icon: Icons.straighten),
    MeasurementField(
        name: 'Inside Leg',
        hint: 'Measure inside leg seam to ankle',
        icon: Icons.straighten),
  ];

  @override
  void initState() {
    super.initState();
    for (var field in _fields) {
      _controllers[field.name] = TextEditingController();
    }
    _nameController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _controllers.forEach((key, controller) {
      controller.dispose();
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = _nameController.text.trim();
    return Scaffold(
      appBar: AppBar(
        title: name.isEmpty
            ? const Text('Manual Entry')
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Text(
                    'Manual Entry',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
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
                      Text('Enter Measurements', style: AppTheme.h2),
                      const SizedBox(height: AppConstants.spacingS),
                      Text(
                        'Enter all measurements in centimeters',
                        style: AppTheme.bodyMedium,
                      ),
                      const SizedBox(height: AppConstants.spacingXL),

                      // Client Name Field
                      CustomInput(
                        label: 'Client Name',
                        hint: 'Enter the client\'s name',
                        controller: _nameController,
                        keyboardType: TextInputType.name,
                        prefixIcon: const Icon(
                          Icons.person_outline,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingXL),

                      // Info Card
                      Container(
                        padding: const EdgeInsets.all(AppConstants.spacingL),
                        decoration: BoxDecoration(
                          color: AppTheme.secondaryCoolMint.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusM,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline,
                              color: AppTheme.primaryBlue,
                            ),
                            const SizedBox(width: AppConstants.spacingM),
                            Expanded(
                              child: Text(
                                'Tap on measurement name for measuring guide',
                                style: AppTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingXL),

                      // Measurement Fields
                      ..._fields.map((field) {
                        return Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppConstants.spacingL,
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                icon: Icon(
                                  Icons.help_outline,
                                  color: AppTheme.primaryBlue,
                                ),
                                onPressed: () {
                                  _showMeasurementGuide(context, field);
                                },
                              ),
                              Expanded(
                                child: CustomInput(
                                  label: field.name,
                                  hint: field.hint,
                                  controller: _controllers[field.name],
                                  keyboardType: TextInputType.number,
                                  suffixIcon: Padding(
                                    padding: const EdgeInsets.all(
                                      AppConstants.spacingM,
                                    ),
                                    child: Text(
                                      'cm',
                                      style: AppTheme.bodyMedium,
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
                    text: 'Clear All',
                    onPressed: () {
                      _controllers.forEach((key, controller) {
                        controller.clear();
                      });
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
    // Collect non-empty fields
    final Map<String, String> fieldKeyMap = {
      'Chest': 'chest',
      'Waist': 'waist',
      'Hips': 'hips',
      'Shoulder': 'shoulder',
      'Sleeve': 'sleeve',
      'Neck': 'neck',
      'Inseam': 'inseam',
      'Arm Length': 'arm_length',
      'Leg Length': 'leg_length',
      'Leg Waist': 'leg_waist',
      'Seat': 'seat',
      'Thigh': 'thigh',
      'Knee': 'knee',
      'Bottom': 'bottom',
      'Inside Leg': 'inside_leg',
    };

    final Map<String, MeasurementValue> measurements = {};
    for (final entry in fieldKeyMap.entries) {
      final text = _controllers[entry.key]?.text.trim() ?? '';
      if (text.isNotEmpty) {
        final value = double.tryParse(text);
        if (value != null) {
          measurements[entry.value] =
              MeasurementValue(value: value, unit: 'cm');
        }
      }
    }

    if (measurements.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter at least one measurement')),
      );
      return;
    }

    // ignore: avoid_print
    print('[ManualEntry] Saving ${measurements.length} fields: ${measurements.keys.toList()}');
    // ignore: avoid_print
    print('[ManualEntry] Values: ${measurements.map((k, v) => MapEntry(k, v.value))}');

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('You must be logged in to save measurements')),
      );
      return;
    }

    final name = _nameController.text.trim();
    final success =
        await context.read<MeasurementProvider>().saveManualMeasurement(
              userId: uid,
              gender: 'unspecified',
              measurements: measurements,
              clientName: name.isNotEmpty ? name : null,
            );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Measurements saved!'),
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

  void _showMeasurementGuide(BuildContext context, MeasurementField field) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('How to Measure: ${field.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              field.icon,
              size: 64,
              color: AppTheme.primaryBlue,
            ),
            const SizedBox(height: AppConstants.spacingL),
            Text(
              field.hint,
              style: AppTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}

class MeasurementField {
  final String name;
  final String hint;
  final IconData icon;

  MeasurementField({
    required this.name,
    required this.hint,
    required this.icon,
  });
}
