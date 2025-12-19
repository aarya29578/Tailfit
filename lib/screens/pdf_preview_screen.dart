import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/app_constants.dart';
import '../widgets/custom_button.dart';

class PdfPreviewScreen extends StatelessWidget {
  const PdfPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PDF Preview'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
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
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTheme.white,
                    borderRadius: BorderRadius.circular(
                      AppConstants.radiusL,
                    ),
                    boxShadow: AppTheme.softShadow,
                  ),
                  padding: const EdgeInsets.all(AppConstants.spacingXXL),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      Center(
                        child: Column(
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                color: AppTheme.primaryBlue.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(
                                  AppConstants.radiusM,
                                ),
                              ),
                              child: const Icon(
                                Icons.straighten,
                                size: 30,
                                color: AppTheme.primaryBlue,
                              ),
                            ),
                            const SizedBox(height: AppConstants.spacingL),
                            Text(
                              AppConstants.appName,
                              style: AppTheme.h1.copyWith(
                                color: AppTheme.primaryBlue,
                              ),
                            ),
                            Text(
                              'Measurement Report',
                              style: AppTheme.bodyLarge,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingXXL),

                      // Client Info
                      Container(
                        padding: const EdgeInsets.all(AppConstants.spacingL),
                        decoration: BoxDecoration(
                          color: AppTheme.accentLightGray,
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusM,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Client Information', style: AppTheme.h3),
                            const SizedBox(height: AppConstants.spacingM),
                            _buildInfoRow('Name:', 'John Doe'),
                            _buildInfoRow('Date:', '2024-01-15'),
                            _buildInfoRow('Method:', 'AI Measurement'),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingXL),

                      // Measurements Table
                      Text('Body Measurements', style: AppTheme.h3),
                      const SizedBox(height: AppConstants.spacingL),
                      Table(
                        border: TableBorder.all(
                          color: AppTheme.accentLightGray,
                          width: 1,
                        ),
                        children: [
                          _buildTableRow(
                            'Measurement',
                            'Value',
                            isHeader: true,
                          ),
                          _buildTableRow('Chest', '98.5 cm'),
                          _buildTableRow('Waist', '82.0 cm'),
                          _buildTableRow('Hips', '95.3 cm'),
                          _buildTableRow('Shoulder', '45.2 cm'),
                          _buildTableRow('Sleeve', '60.5 cm'),
                          _buildTableRow('Neck', '38.0 cm'),
                          _buildTableRow('Inseam', '80.0 cm'),
                          _buildTableRow('Arm Length', '58.5 cm'),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spacingXL),

                      // Notes
                      Container(
                        padding: const EdgeInsets.all(AppConstants.spacingL),
                        decoration: BoxDecoration(
                          color: AppTheme.secondaryCoolMint.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusM,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Notes',
                                style: AppTheme.bodyLarge.copyWith(
                                  fontWeight: FontWeight.w600,
                                )),
                            const SizedBox(height: AppConstants.spacingS),
                            Text(
                              'All measurements are in centimeters and taken using AI-powered technology. Average confidence score: 92%',
                              style: AppTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingXXL),

                      // Footer
                      Center(
                        child: Column(
                          children: [
                            Divider(color: AppTheme.accentLightGray),
                            const SizedBox(height: AppConstants.spacingL),
                            Text(
                              'Generated by ${AppConstants.appName}',
                              style: AppTheme.bodySmall,
                            ),
                            Text(
                              'AI Body Measurement Technology',
                              style: AppTheme.bodySmall,
                            ),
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
                    text: 'Download PDF',
                    icon: Icons.download,
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('PDF downloaded successfully'),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: AppConstants.spacingM),
                  SecondaryButton(
                    text: 'Share',
                    icon: Icons.share,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppConstants.spacingS),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: AppTheme.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(value, style: AppTheme.bodyMedium),
        ],
      ),
    );
  }

  TableRow _buildTableRow(String label, String value, {bool isHeader = false}) {
    return TableRow(
      decoration: BoxDecoration(
        color: isHeader ? AppTheme.primaryBlue : AppTheme.white,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.all(AppConstants.spacingM),
          child: Text(
            label,
            style: isHeader
                ? AppTheme.bodyLarge.copyWith(
                    color: AppTheme.white,
                    fontWeight: FontWeight.w600,
                  )
                : AppTheme.bodyMedium,
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppConstants.spacingM),
          child: Text(
            value,
            style: isHeader
                ? AppTheme.bodyLarge.copyWith(
                    color: AppTheme.white,
                    fontWeight: FontWeight.w600,
                  )
                : AppTheme.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
          ),
        ),
      ],
    );
  }
}
