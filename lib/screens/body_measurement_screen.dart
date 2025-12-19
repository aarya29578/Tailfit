import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme/app_theme.dart';
import '../core/constants/app_constants.dart';

class BodyMeasurementScreen extends StatefulWidget {
  final Map<String, dynamic> measurements;
  final Map<String, dynamic>? confidences;

  const BodyMeasurementScreen({
    super.key,
    required this.measurements,
    this.confidences,
  });

  @override
  State<BodyMeasurementScreen> createState() => _BodyMeasurementScreenState();
}

class _BodyMeasurementScreenState extends State<BodyMeasurementScreen> {
  bool useInches = false;

  double _toDisplayCm(double? value) {
    if (value == null) return double.nan;
    return useInches ? (value / 2.54) : value;
  }

  String _unitLabel() => useInches ? 'inch' : 'cm';

  /// --------------------------------------------------------
  /// NORMALIZE BACKEND KEYS (shoulder_cm → shoulder)
  /// --------------------------------------------------------
  Map<String, double> normalizeMeasurements(Map<String, dynamic> raw) {
    final Map<String, double> result = {};

    raw.forEach((key, value) {
      if (value == null) return;

      double? val;
      if (value is num) {
        val = value.toDouble();
      } else if (value is String) {
        val = double.tryParse(value);
      }

      if (val == null) return;

      // Remove backend suffix: shoulder_cm → shoulder
      String normalized = key.replaceAll("_cm", "");

      // Normalize naming
      if (normalized == "hip") normalized = "hips";
      if (normalized == "arm") normalized = "bicep";
      if (normalized == "leg") normalized = "inseam";

      result[normalized] = val;
    });

    return result;
  }

  Future<void> _saveMeasurements() async {
    final prefs = await SharedPreferences.getInstance();
    final data = {
      'measurements': widget.measurements,
      'confidences': widget.confidences ?? {},
      'unit': useInches ? 'inch' : 'cm',
      'savedAt': DateTime.now().toIso8601String(),
    };

    await prefs.setString('saved_measurements', data.toString());

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Measurements saved!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = normalizeMeasurements(widget.measurements);
    final c = widget.confidences ?? {};

    final overallConfidence = (c['overall_confidence'] as num?)?.toDouble();

    /// --------------------------------------------------------
    /// ONLY VALID MEASUREMENTS (Your backend supports these)
    /// --------------------------------------------------------
    final items = <_Item>[
      _Item('shoulder', Icons.straighten),
      _Item('chest', Icons.fitness_center),
      _Item('waist', Icons.accessibility_new),
      _Item('hips', Icons.accessibility),
      _Item('inseam', Icons.compress),
      _Item('bicep', Icons.accessibility_new),
      _Item('thigh', Icons.directions_walk),
      _Item('height', Icons.height),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Body Measurements'),
        actions: [
          Row(
            children: [
              Text('cm', style: AppTheme.bodySmall),
              Switch(
                value: useInches,
                onChanged: (v) => setState(() => useInches = v),
              ),
              Text('inch', style: AppTheme.bodySmall),
              const SizedBox(width: AppConstants.spacingM),
            ],
          )
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (overallConfidence != null)
              Padding(
                padding: const EdgeInsets.all(AppConstants.spacingL),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppConstants.spacingL),
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryCoolMint.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(AppConstants.radiusM),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.verified, color: AppTheme.success),
                      const SizedBox(width: AppConstants.spacingM),
                      Expanded(
                        child: Text(
                          'AI Confidence: ${(overallConfidence * 100).toStringAsFixed(0)}%',
                          style: AppTheme.bodyLarge,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(AppConstants.spacingL),
                itemBuilder: (context, index) {
                  final item = items[index];

                  double? rawVal = m[item.key];
                  final val = _toDisplayCm(rawVal);

                  /// Correct confidence key → shoulder_cm, chest_cm, etc.
                  final conf = (c['${item.key}_cm'] as num?)?.toDouble();

                  return _MeasurementCard(
                    icon: item.icon,
                    child: MeasurementRow(
                      label: _label(item.key),
                      value: val.isNaN ? '-' : val.toStringAsFixed(2),
                      confidence: conf,
                      unit: _unitLabel(),
                    ),
                  );
                },
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppConstants.spacingM),
                itemCount: items.length,
              ),
            ),

            Container(
              padding: const EdgeInsets.all(AppConstants.spacingXL),
              decoration: BoxDecoration(
                color: AppTheme.white,
                boxShadow: AppTheme.cardShadow,
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.save),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryBlue,
                    foregroundColor: AppTheme.white,
                    padding: const EdgeInsets.symmetric(
                      vertical: AppConstants.spacingM,
                    ),
                  ),
                  onPressed: _saveMeasurements,
                  label: const Text('Save Measurements'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _label(String key) {
    switch (key) {
      case 'shoulder':
        return 'Shoulder';
      case 'chest':
        return 'Chest';
      case 'waist':
        return 'Waist';
      case 'hips':
        return 'Hips';
      case 'inseam':
        return 'Inseam';
      case 'bicep':
        return 'Bicep';
      case 'thigh':
        return 'Thigh';
      case 'height':
        return 'Height';
      default:
        return key;
    }
  }
}

class _Item {
  final String key;
  final IconData icon;
  _Item(this.key, this.icon);
}

class _MeasurementCard extends StatelessWidget {
  final IconData icon;
  final Widget child;
  const _MeasurementCard({required this.icon, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingL),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppTheme.primaryBlue),
          const SizedBox(width: AppConstants.spacingM),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class MeasurementRow extends StatelessWidget {
  final String label;
  final String value;
  final double? confidence;
  final String unit;

  const MeasurementRow({
    super.key,
    required this.label,
    required this.value,
    required this.confidence,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTheme.h3),
        const SizedBox(height: AppConstants.spacingXS),
        Row(
          children: [
            Text(
              '$value $unit',
              style: AppTheme.bodyLarge.copyWith(
                fontWeight: FontWeight.w600,
                color: AppTheme.primaryBlue,
              ),
            ),
            const SizedBox(width: AppConstants.spacingS),
            if (confidence != null)
              Text(
                'Confidence ${(confidence! * 100).toStringAsFixed(0)}%',
                style: AppTheme.bodySmall.copyWith(
                  color: AppTheme.accentDarkGray,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
