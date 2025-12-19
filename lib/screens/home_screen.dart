import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/app_constants.dart';
import '../widgets/custom_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(AppConstants.spacingXL),
                decoration: BoxDecoration(
                  color: const Color(0xFF4A5FE6),
                  boxShadow: AppTheme.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Welcome back!',
                              style: AppTheme.h1.copyWith(
                                color: AppTheme.white,
                              ),
                            ),
                            const SizedBox(height: AppConstants.spacingXS),
                            Text(
                              'Ready for your next measurement?',
                              style: AppTheme.bodyMedium.copyWith(
                                color: AppTheme.white.withOpacity(0.9),
                              ),
                            ),
                          ],
                        ),
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: AppTheme.white.withOpacity(0.2),
                          child: IconButton(
                            icon: const Icon(
                              Icons.person,
                              color: AppTheme.white,
                            ),
                            onPressed: () {
                              Navigator.pushNamed(context, '/settings');
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spacingXL),

              // Quick Actions
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spacingXL,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Quick Actions', style: AppTheme.h2),
                    const SizedBox(height: AppConstants.spacingL),
                    ActionCard(
                      icon: Icons.crop_free,
                      iconColor: AppTheme.white,
                      backgroundColor: const Color(0xFF4A5FE6),
                      title: 'Start Measurement',
                      subtitle: 'AI-powered body scan',
                      onTap: () {
                        Navigator.pushNamed(context, '/reference-object');
                      },
                    ),
                    const SizedBox(height: AppConstants.spacingM),
                    ActionCard(
                      icon: Icons.camera_alt,
                      iconColor: const Color(0xFF4A5FE6),
                      backgroundColor: const Color(0xFFB9FFF8),
                      title: 'OCR Scan',
                      subtitle: 'Import from image',
                      onTap: () {
                        Navigator.pushNamed(context, '/ocr-scan');
                      },
                    ),
                    const SizedBox(height: AppConstants.spacingM),
                    ActionCard(
                      icon: Icons.edit,
                      iconColor: const Color(0xFF4A5FE6),
                      backgroundColor: const Color(0xFFFFD369),
                      title: 'Manual Entry',
                      subtitle: 'Enter measurements',
                      onTap: () {
                        Navigator.pushNamed(context, '/manual-entry');
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spacingXXL),

              // Recent Activity
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spacingXL,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Recent Activity', style: AppTheme.h2),
                        TextButton(
                          onPressed: () {
                            Navigator.pushNamed(context, '/history');
                          },
                          child: const Text('View All'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spacingL),
                    CustomCard(
                      child: Row(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color:
                                  AppTheme.secondaryCoolMint.withOpacity(0.3),
                              borderRadius:
                                  BorderRadius.circular(AppConstants.radiusM),
                            ),
                            child: const Icon(
                              Icons.photo,
                              color: AppTheme.primaryBlue,
                            ),
                          ),
                          const SizedBox(width: AppConstants.spacingL),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'No measurements yet',
                                  style: AppTheme.bodyLarge.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: AppConstants.spacingXS),
                                Text(
                                  'Start your first measurement',
                                  style: AppTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spacingXXL),

              // Tips Card
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spacingXL,
                ),
                child: Container(
                  padding: const EdgeInsets.all(AppConstants.spacingXL),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppTheme.primaryBlue,
                        AppTheme.secondaryCoolMint,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(AppConstants.radiusL),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.lightbulb_outline,
                        color: AppTheme.white,
                        size: AppConstants.iconL,
                      ),
                      const SizedBox(width: AppConstants.spacingL),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Measurement Tips',
                              style: AppTheme.h3.copyWith(
                                color: AppTheme.white,
                              ),
                            ),
                            const SizedBox(height: AppConstants.spacingXS),
                            Text(
                              'Stand against a plain wall with good lighting',
                              style: AppTheme.bodyMedium.copyWith(
                                color: AppTheme.white.withOpacity(0.9),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.spacingXXL),
            ],
          ),
        ),
      ),
    );
  }
}
