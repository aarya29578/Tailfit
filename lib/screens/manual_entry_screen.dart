import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/app_constants.dart';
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
  ];

  @override
  void initState() {
    super.initState();
    for (var field in _fields) {
      _controllers[field.name] = TextEditingController();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manual Entry'),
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
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        Navigator.pushNamedAndRemoveUntil(
                          context,
                          '/home',
                          (route) => false,
                        );
                      }
                    },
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

  @override
  void dispose() {
    _controllers.forEach((key, controller) {
      controller.dispose();
    });
    super.dispose();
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
