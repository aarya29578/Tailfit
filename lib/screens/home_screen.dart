import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/app_constants.dart';
import '../models/measurement_model.dart';
import '../providers/measurement_provider.dart';
import '../widgets/custom_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        context.read<MeasurementProvider>().loadRecentMeasurements(uid);
      }
    });
  }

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
                        Navigator.pushNamed(context, '/height-input');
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
                    Consumer<MeasurementProvider>(
                      builder: (context, mp, _) {
                        if (mp.isLoading) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(AppConstants.spacingXL),
                              child: CircularProgressIndicator(),
                            ),
                          );
                        }
                        if (mp.recentMeasurements.isEmpty) {
                          return CustomCard(
                            child: Row(
                              children: [
                                Container(
                                  width: 60,
                                  height: 60,
                                  decoration: BoxDecoration(
                                    color: AppTheme.secondaryCoolMint
                                        .withOpacity(0.3),
                                    borderRadius: BorderRadius.circular(
                                        AppConstants.radiusM),
                                  ),
                                  child: const Icon(
                                    Icons.photo,
                                    color: AppTheme.primaryBlue,
                                  ),
                                ),
                                const SizedBox(width: AppConstants.spacingL),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'No measurements yet',
                                        style: AppTheme.bodyLarge.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(
                                          height: AppConstants.spacingXS),
                                      Text(
                                        'Start your first measurement',
                                        style: AppTheme.bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }
                        return Column(
                          children: mp.recentMeasurements
                              .map((m) => _MeasurementCard(measurement: m))
                              .toList(),
                        );
                      },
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

class _MeasurementCard extends StatelessWidget {
  final MeasurementModel measurement;

  const _MeasurementCard({required this.measurement});

  @override
  Widget build(BuildContext context) {
    // Pick up to 3 key measurements to preview
    const previewOrder = [
      'chest',
      'bust',
      'waist',
      'hips',
      'shoulder',
      'shoulder_width',
      'neck',
      'inseam',
      'sleeve',
      'sleeve_length',
      'arm_length',
      'leg_length',
      'leg_waist',
      'seat',
      'thigh',
      'knee',
      'bottom',
      'inside_leg',
    ];
    final previews = previewOrder
        .where((k) => measurement.measurements.containsKey(k))
        .take(3)
        .map((k) {
      final mv = measurement.measurements[k]!;
      final label = _fieldLabel(k);
      return '$label: ${mv.value.toStringAsFixed(1)} ${mv.unit}';
    }).toList();

    final dateStr = _formatDate(measurement.createdAt);
    final sourceLabel = measurement.source == MeasurementSource.manual
        ? 'Manual'
        : measurement.source == MeasurementSource.ocr
            ? 'OCR'
            : 'AI Scan';

    return Padding(
      padding: const EdgeInsets.only(bottom: AppConstants.spacingM),
      child: CustomCard(
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppTheme.primaryBlue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppConstants.radiusM),
              ),
              child: const Icon(
                Icons.straighten,
                color: AppTheme.primaryBlue,
              ),
            ),
            const SizedBox(width: AppConstants.spacingL),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              measurement.clientName != null &&
                                      measurement.clientName!.isNotEmpty
                                  ? measurement.clientName!
                                  : sourceLabel,
                              style: AppTheme.bodyLarge
                                  .copyWith(fontWeight: FontWeight.w600),
                            ),
                            if (measurement.clientName != null &&
                                measurement.clientName!.isNotEmpty)
                              Text(
                                sourceLabel,
                                style: AppTheme.bodySmall
                                    .copyWith(color: AppTheme.textGray),
                              ),
                          ],
                        ),
                      ),
                      Text(dateStr, style: AppTheme.bodySmall),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spacingXS),
                  if (previews.isNotEmpty)
                    Text(
                      previews.join('  ·  '),
                      style: AppTheme.bodyMedium
                          .copyWith(color: AppTheme.textGray),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    )
                  else
                    Text(
                      '${measurement.measurements.length} measurements saved',
                      style: AppTheme.bodyMedium
                          .copyWith(color: AppTheme.textGray),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatDate(DateTime dt) {
    const months = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${months[dt.month]} ${dt.day}, ${dt.year}';
  }

  static String _fieldLabel(String key) {
    const map = {
      'chest': 'Chest',
      'bust': 'Bust',
      'waist': 'Waist',
      'hips': 'Hips',
      'shoulder': 'Shoulder',
      'shoulder_width': 'Shoulder',
      'neck': 'Neck',
      'inseam': 'Inseam',
      'sleeve': 'Sleeve',
      'sleeve_length': 'Sleeve',
      'arm_length': 'Arm Length',
      'leg_length': 'Leg Length',
      'leg_waist': 'Leg Waist',
      'seat': 'Seat',
      'thigh': 'Thigh',
      'knee': 'Knee',
      'bottom': 'Bottom',
      'inside_leg': 'Inside Leg',
    };
    return map[key] ??
        key.split('_').map((w) => w[0].toUpperCase() + w.substring(1)).join(' ');
  }
}
