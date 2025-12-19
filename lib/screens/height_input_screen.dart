import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/constants/app_constants.dart';

class HeightInputScreen extends StatefulWidget {
  const HeightInputScreen({super.key});

  @override
  State<HeightInputScreen> createState() => _HeightInputScreenState();
}

class _HeightInputScreenState extends State<HeightInputScreen> {
  final _formKey = GlobalKey<FormState>();

  // Toggle: true → use centimeters, false → use feet+inches
  bool _useCm = true;

  // Controllers
  final TextEditingController _cmController = TextEditingController();
  final TextEditingController _feetController = TextEditingController();
  final TextEditingController _inchesController = TextEditingController();

  @override
  void dispose() {
    _cmController.dispose();
    _feetController.dispose();
    _inchesController.dispose();
    super.dispose();
  }

  double? _computeHeightCm() {
    if (_useCm) {
      final cmText = _cmController.text.trim();
      final cm = double.tryParse(cmText);
      if (cm == null || cm <= 0) return null;
      return cm;
    } else {
      final feet = int.tryParse(_feetController.text.trim());
      final inches = int.tryParse(_inchesController.text.trim());
      if (feet == null || feet <= 0) return null;
      if (inches == null || inches < 0 || inches > 11) return null;
      final cm = feet * 30.48 + inches * 2.54;
      return cm;
    }
  }

  void _onContinue() {
    if (!_formKey.currentState!.validate()) return;
    final cm = _computeHeightCm();
    if (cm == null || cm <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid height.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    Navigator.pushNamed(
      context,
      '/guided-capture',
      arguments: {
        'height_cm': cm,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Enter Your Height'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.spacingXL),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Enter Your Height', style: AppTheme.h1),
                const SizedBox(height: AppConstants.spacingL),

                // Toggle Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Text('Use feet & inches', style: AppTheme.bodyMedium),
                    Switch(
                      value: _useCm,
                      onChanged: (v) {
                        setState(() => _useCm = v);
                      },
                    ),
                    Text('Use cm', style: AppTheme.bodyMedium),
                  ],
                ),

                const SizedBox(height: AppConstants.spacingL),

                if (_useCm) ...[
                  Text('Centimeters', style: AppTheme.h3),
                  const SizedBox(height: AppConstants.spacingS),
                  TextFormField(
                    controller: _cmController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Height (cm)',
                      filled: true,
                      fillColor: AppTheme.secondaryCoolMint.withOpacity(0.15),
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(AppConstants.radiusM),
                        borderSide:
                            const BorderSide(color: AppTheme.primaryBlue),
                      ),
                    ),
                    validator: (value) {
                      final cm = double.tryParse((value ?? '').trim());
                      if (cm == null || cm <= 0) {
                        return 'Enter a valid height in cm';
                      }
                      return null;
                    },
                  ),
                ] else ...[
                  Text('Feet & Inches', style: AppTheme.h3),
                  const SizedBox(height: AppConstants.spacingS),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _feetController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Feet',
                            filled: true,
                            fillColor:
                                AppTheme.secondaryCoolMint.withOpacity(0.15),
                            border: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(AppConstants.radiusM),
                              borderSide:
                                  const BorderSide(color: AppTheme.primaryBlue),
                            ),
                          ),
                          validator: (value) {
                            final feet = int.tryParse((value ?? '').trim());
                            if (feet == null || feet <= 0) {
                              return 'Feet must be > 0';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: AppConstants.spacingM),
                      Expanded(
                        child: TextFormField(
                          controller: _inchesController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Inches',
                            filled: true,
                            fillColor:
                                AppTheme.secondaryCoolMint.withOpacity(0.15),
                            border: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(AppConstants.radiusM),
                              borderSide:
                                  const BorderSide(color: AppTheme.primaryBlue),
                            ),
                          ),
                          validator: (value) {
                            final inches = int.tryParse((value ?? '').trim());
                            if (inches == null || inches < 0 || inches > 11) {
                              return 'Inches must be 0–11';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                ],

                const Spacer(),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _onContinue,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryBlue,
                      foregroundColor: AppTheme.white,
                      padding: const EdgeInsets.symmetric(
                        vertical: AppConstants.spacingM,
                      ),
                    ),
                    child: const Text('Continue'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
