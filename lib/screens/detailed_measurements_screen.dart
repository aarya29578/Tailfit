import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/app_constants.dart';
import '../widgets/custom_button.dart';

class DetailedMeasurementsScreen extends StatelessWidget {
  const DetailedMeasurementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final measurements = _getMockMeasurements();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detailed Measurements'),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: () {},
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
                    Text('Complete Measurement Report', style: AppTheme.h2),
                    const SizedBox(height: AppConstants.spacingS),
                    Text(
                      'Compare AI measurements with manual adjustments',
                      style: AppTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppConstants.spacingXL),

                    // Measurement Table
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
                                  flex: 2,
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
                                    'AI Value',
                                    style: AppTheme.bodyMedium.copyWith(
                                      color: AppTheme.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    'Confidence',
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
                          ...measurements.asMap().entries.map((entry) {
                            final index = entry.key;
                            final measurement = entry.value;
                            return Container(
                              padding: const EdgeInsets.all(
                                AppConstants.spacingL,
                              ),
                              decoration: BoxDecoration(
                                color: index.isEven
                                    ? AppTheme.white
                                    : AppTheme.accentLightGray.withOpacity(0.5),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      measurement.name,
                                      style: AppTheme.bodyLarge,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      '${measurement.value} ${measurement.unit}',
                                      style: AppTheme.bodyMedium.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppConstants.spacingS,
                                        vertical: AppConstants.spacingXS,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _getConfidenceColor(
                                          measurement.confidence,
                                        ).withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(
                                          AppConstants.radiusS,
                                        ),
                                      ),
                                      child: Text(
                                        '${(measurement.confidence * 100).toInt()}%',
                                        style: AppTheme.bodySmall.copyWith(
                                          color: _getConfidenceColor(
                                            measurement.confidence,
                                          ),
                                          fontWeight: FontWeight.w600,
                                        ),
                                        textAlign: TextAlign.center,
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
                    const SizedBox(height: AppConstants.spacingXL),

                    // Confidence Legend
                    Container(
                      padding: const EdgeInsets.all(AppConstants.spacingL),
                      decoration: BoxDecoration(
                        color: AppTheme.white,
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusM,
                        ),
                        boxShadow: AppTheme.cardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Confidence Levels',
                            style: AppTheme.h3,
                          ),
                          const SizedBox(height: AppConstants.spacingM),
                          _buildLegendItem(
                            'High',
                            '90-100%',
                            AppTheme.success,
                          ),
                          _buildLegendItem(
                            'Medium',
                            '80-89%',
                            AppTheme.warmYellow,
                          ),
                          _buildLegendItem(
                            'Low',
                            'Below 80%',
                            AppTheme.error,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Action
            Container(
              padding: const EdgeInsets.all(AppConstants.spacingXL),
              decoration: BoxDecoration(
                color: AppTheme.white,
                boxShadow: AppTheme.cardShadow,
              ),
              child: PrimaryButton(
                text: 'Export as PDF',
                icon: Icons.picture_as_pdf,
                onPressed: () {
                  Navigator.pushNamed(context, '/pdf-preview');
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(String label, String range, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppConstants.spacingS),
      child: Row(
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppConstants.radiusS),
            ),
          ),
          const SizedBox(width: AppConstants.spacingM),
          Text('$label:', style: AppTheme.bodyMedium),
          const SizedBox(width: AppConstants.spacingS),
          Text(
            range,
            style: AppTheme.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Color _getConfidenceColor(double confidence) {
    if (confidence >= 0.9) return AppTheme.success;
    if (confidence >= 0.8) return AppTheme.warmYellow;
    return AppTheme.error;
  }

  List<MeasurementDetail> _getMockMeasurements() {
    return [
      MeasurementDetail(
          name: 'Chest', value: '98.5', unit: 'cm', confidence: 0.95),
      MeasurementDetail(
          name: 'Waist', value: '82.0', unit: 'cm', confidence: 0.92),
      MeasurementDetail(
          name: 'Hips', value: '95.3', unit: 'cm', confidence: 0.94),
      MeasurementDetail(
          name: 'Shoulder Width', value: '45.2', unit: 'cm', confidence: 0.88),
      MeasurementDetail(
          name: 'Sleeve Length', value: '60.5', unit: 'cm', confidence: 0.90),
      MeasurementDetail(
          name: 'Neck', value: '38.0', unit: 'cm', confidence: 0.93),
      MeasurementDetail(
          name: 'Inseam', value: '80.0', unit: 'cm', confidence: 0.91),
      MeasurementDetail(
          name: 'Arm Length', value: '58.5', unit: 'cm', confidence: 0.89),
      MeasurementDetail(
          name: 'Thigh', value: '56.0', unit: 'cm', confidence: 0.87),
      MeasurementDetail(
          name: 'Calf', value: '38.5', unit: 'cm', confidence: 0.90),
    ];
  }
}

class MeasurementDetail {
  final String name;
  final String value;
  final String unit;
  final double confidence;

  MeasurementDetail({
    required this.name,
    required this.value,
    required this.unit,
    required this.confidence,
  });
}
