import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/app_constants.dart';
import '../models/measurement_model.dart';
import '../providers/measurement_provider.dart';
import '../widgets/custom_card.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        context.read<MeasurementProvider>().loadMeasurements(uid);
      }
    });
  }

  Future<void> _refresh() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      await context.read<MeasurementProvider>().loadMeasurements(uid);
    }
  }

  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
      ),
      body: SafeArea(
        child: Consumer<MeasurementProvider>(
          builder: (context, mp, _) {
            if (mp.isHistoryLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (mp.measurements.isEmpty) {
              return RefreshIndicator(
                onRefresh: _refresh,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: SizedBox(
                    height: MediaQuery.of(context).size.height * 0.7,
                    child: _buildEmptyState(),
                  ),
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView.builder(
                padding: const EdgeInsets.all(AppConstants.spacingL),
                itemCount: mp.measurements.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding:
                        const EdgeInsets.only(bottom: AppConstants.spacingL),
                    child: _HistoryCard(measurement: mp.measurements[index]),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: AppTheme.secondaryCoolMint.withOpacity(0.3),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.history,
              size: 60,
              color: AppTheme.primaryBlue,
            ),
          ),
          const SizedBox(height: AppConstants.spacingXL),
          Text('No History Yet', style: AppTheme.h2),
          const SizedBox(height: AppConstants.spacingS),
          Text(
            'Your measurement history will appear here',
            style: AppTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final MeasurementModel measurement;

  const _HistoryCard({required this.measurement});

  @override
  Widget build(BuildContext context) {
    final source = measurement.source;
    final IconData icon;
    final String sourceLabel;
    switch (source) {
      case MeasurementSource.ai:
        icon = Icons.crop_free;
        sourceLabel = 'AI Measurement';
        break;
      case MeasurementSource.ocr:
        icon = Icons.camera_alt;
        sourceLabel = 'OCR Scan';
        break;
      default:
        icon = Icons.edit;
        sourceLabel = 'Manual Entry';
    }

    final dateStr = _formatDate(measurement.createdAt);
    final count = measurement.measurements.length;

    // Build short preview of key values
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
      'leg_length',
      'leg_waist',
      'seat',
      'thigh',
      'knee',
      'bottom',
      'inside_leg',
    ];
    final previewParts = previewOrder
        .where((k) => measurement.measurements.containsKey(k))
        .take(2)
        .map((k) {
      final mv = measurement.measurements[k]!;
      final label = _fieldLabel(k);
      return '$label: ${mv.value.toStringAsFixed(1)} ${mv.unit}';
    }).toList();

    return CustomCard(
      onTap: () {
        // Reconstruct data in format MeasurementResultsScreen expects
        final apiResult = {
          'measurements': {
            for (final e in measurement.measurements.entries)
              e.key: e.value.value,
          },
          'confidences': {
            for (final e in measurement.measurements.entries)
              e.key: e.value.confidence ?? 0.85,
          },
        };
        Navigator.pushNamed(context, '/results',
            arguments: {'apiResult': apiResult});
      },
      child: Row(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: AppTheme.secondaryCoolMint.withOpacity(0.3),
              borderRadius: BorderRadius.circular(AppConstants.radiusM),
            ),
            child: Icon(icon,
                size: AppConstants.iconL, color: AppTheme.primaryBlue),
          ),
          const SizedBox(width: AppConstants.spacingL),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(sourceLabel, style: AppTheme.h3),
                    Text(dateStr,
                        style: AppTheme.bodySmall
                            .copyWith(color: AppTheme.textGray)),
                  ],
                ),
                const SizedBox(height: AppConstants.spacingXS),
                if (previewParts.isNotEmpty)
                  Text(
                    previewParts.join('  ·  '),
                    style:
                        AppTheme.bodyMedium.copyWith(color: AppTheme.textGray),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                const SizedBox(height: AppConstants.spacingXS),
                Text(
                  '$count measurements',
                  style:
                      AppTheme.bodySmall.copyWith(color: AppTheme.primaryBlue),
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios,
              size: 16, color: AppTheme.textGray),
        ],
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
      'Dec',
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
