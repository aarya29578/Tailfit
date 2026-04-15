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

  // Toggle: true  use centimeters, false  use feet+inches
  bool _useCm = true;

  // Gender selection: 'male' or 'female'
  String? _selectedGender;

  // Dropdown selections
  int? _selectedCm;           // 50 – 243
  int? _selectedFeet;         // 1 – 8
  int? _selectedInches = 0;   // 0 – 11

  @override
  void dispose() {
    super.dispose();
  }

  double? _computeHeightCm() {
    if (_useCm) {
      if (_selectedCm == null) return null;
      return _selectedCm!.toDouble();
    } else {
      if (_selectedFeet == null) return null;
      final inches = _selectedInches ?? 0;
      return _selectedFeet! * 30.48 + inches * 2.54;
    }
  }

  void _onContinue() {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedGender == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select your gender.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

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
        'gender': _selectedGender,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Enter Your Details'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spacingXL),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Enter Your Details', style: AppTheme.h1),
                  const SizedBox(height: AppConstants.spacingL),

                  // Gender Selection
                  Text('Gender', style: AppTheme.h3),
                  const SizedBox(height: AppConstants.spacingS),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedGender = 'male'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppConstants.spacingM,
                            ),
                            decoration: BoxDecoration(
                              color: _selectedGender == 'male'
                                  ? AppTheme.primaryBlue
                                  : AppTheme.secondaryCoolMint
                                      .withOpacity(0.15),
                              borderRadius:
                                  BorderRadius.circular(AppConstants.radiusM),
                              border: Border.all(
                                color: _selectedGender == 'male'
                                    ? AppTheme.primaryBlue
                                    : AppTheme.accentLightGray,
                                width: 2,
                              ),
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.male,
                                  size: 40,
                                  color: _selectedGender == 'male'
                                      ? AppTheme.white
                                      : AppTheme.primaryBlue,
                                ),
                                const SizedBox(height: AppConstants.spacingXS),
                                Text(
                                  'Male',
                                  style: AppTheme.h3.copyWith(
                                    color: _selectedGender == 'male'
                                        ? AppTheme.white
                                        : AppTheme.textDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppConstants.spacingM),
                      Expanded(
                        child: GestureDetector(
                          onTap: () =>
                              setState(() => _selectedGender = 'female'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppConstants.spacingM,
                            ),
                            decoration: BoxDecoration(
                              color: _selectedGender == 'female'
                                  ? AppTheme.primaryBlue
                                  : AppTheme.secondaryCoolMint
                                      .withOpacity(0.15),
                              borderRadius:
                                  BorderRadius.circular(AppConstants.radiusM),
                              border: Border.all(
                                color: _selectedGender == 'female'
                                    ? AppTheme.primaryBlue
                                    : AppTheme.accentLightGray,
                                width: 2,
                              ),
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.female,
                                  size: 40,
                                  color: _selectedGender == 'female'
                                      ? AppTheme.white
                                      : AppTheme.primaryBlue,
                                ),
                                const SizedBox(height: AppConstants.spacingXS),
                                Text(
                                  'Female',
                                  style: AppTheme.h3.copyWith(
                                    color: _selectedGender == 'female'
                                        ? AppTheme.white
                                        : AppTheme.textDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppConstants.spacingXL),

                  Text('Height', style: AppTheme.h3),
                  const SizedBox(height: AppConstants.spacingS),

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

                  const SizedBox(height: AppConstants.spacingM),

                  if (_useCm) ...[
                    // ── CM Dropdown (50 cm → 243 cm ≈ 8 feet) ────────────
                    DropdownButtonFormField<int>(
                      value: _selectedCm,
                      isExpanded: true,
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
                      items: List.generate(
                        243 - 50 + 1,
                        (i) {
                          final cm = 50 + i;
                          return DropdownMenuItem(
                            value: cm,
                            child: Text('$cm cm'),
                          );
                        },
                      ),
                      onChanged: (v) => setState(() => _selectedCm = v),
                      validator: (_) =>
                          _selectedCm == null ? 'Please select a height' : null,
                    ),
                  ] else ...[
                    // ── Feet + Inches Dropdowns ────────────────────────────
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            value: _selectedFeet,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: 'Feet',
                              filled: true,
                              fillColor:
                                  AppTheme.secondaryCoolMint.withOpacity(0.15),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                    AppConstants.radiusM),
                                borderSide: const BorderSide(
                                    color: AppTheme.primaryBlue),
                              ),
                            ),
                            items: List.generate(
                              8, // 1 ft → 8 ft
                              (i) => DropdownMenuItem(
                                value: i + 1,
                                child: Text('${i + 1} ft'),
                              ),
                            ),
                            onChanged: (v) =>
                                setState(() => _selectedFeet = v),
                            validator: (_) => _selectedFeet == null
                                ? 'Select feet'
                                : null,
                          ),
                        ),
                        const SizedBox(width: AppConstants.spacingM),
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            value: _selectedInches,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: 'Inches',
                              filled: true,
                              fillColor:
                                  AppTheme.secondaryCoolMint.withOpacity(0.15),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                    AppConstants.radiusM),
                                borderSide: const BorderSide(
                                    color: AppTheme.primaryBlue),
                              ),
                            ),
                            items: List.generate(
                              12, // 0 in → 11 in
                              (i) => DropdownMenuItem(
                                value: i,
                                child: Text('$i in'),
                              ),
                            ),
                            onChanged: (v) =>
                                setState(() => _selectedInches = v),
                          ),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: AppConstants.spacingXL),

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
                  SizedBox(
                      height: MediaQuery.of(context).viewInsets.bottom +
                          AppConstants.spacingXL),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
