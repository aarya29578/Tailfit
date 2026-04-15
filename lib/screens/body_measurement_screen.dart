import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/constants/app_constants.dart';
import '../models/measurement_model.dart';
import '../providers/measurement_provider.dart';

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
  bool _isSaved = false;
  bool _isSaving = false;

  double _toDisplayCm(double? value) {
    if (value == null) return double.nan;
    return useInches ? (value / 2.54) : value;
  }

  String _unitLabel() => useInches ? 'inch' : 'cm';

  // -----------------------------------------------------------------------
  // Canonical keys — the 8 measurements shown on-screen.
  // -----------------------------------------------------------------------
  static const _canonicalKeys = [
    'shoulder',
    'chest',
    'waist',
    'hips',
    'inseam',
    'bicep',
    'thigh',
    'leg_length',
    'leg_waist',
    'seat',
    'knee',
    'bottom',
    'height',
  ];

  // Maps ANY raw Firestore / backend key → canonical key.
  // Handles suffixes (_cm, _mm), aliases, spelling variants.
  static String _normalizeKey(String raw) {
    final k = raw
        .toLowerCase()
        .replaceAll('_cm', '')
        .replaceAll('_mm', '')
        .replaceAll(' ', '_')
        .trim();
    const aliases = <String, String>{
      // shoulder variants
      'shoulder_width': 'shoulder',
      'shoulder_w': 'shoulder',
      'shoulders': 'shoulder',
      // chest / bust variants
      'bust': 'chest',
      'chest_size': 'chest',
      'bust_size': 'chest',
      // hip variants
      'hip': 'hips',
      'hip_size': 'hips',
      'hips_size': 'hips',
      // inseam / leg variants
      'leg': 'inseam',
      'inseam_length': 'inseam',
      // leg sub-measurements (kept as their own canonical keys)
      'leg_length_cm': 'leg_length',
      'leg_waist_cm': 'leg_waist',
      'seat_cm': 'seat',
      'knee_cm': 'knee',
      'bottom_cm': 'bottom',
      // bicep / arm variants
      'arm': 'bicep',
      'arm_length': 'bicep',
      'upper_arm': 'bicep',
      'bicep_circumference': 'bicep',
      // thigh variants
      'thigh_circumference': 'thigh',
      // calf (not shown but don't drop it)
      'calf_circumference': 'calf',
    };
    return aliases[k] ?? k;
  }

  // -----------------------------------------------------------------------
  // Normalize raw backend map → canonical Map<String, double>
  // -----------------------------------------------------------------------
  Map<String, double> normalizeMeasurements(Map<String, dynamic> raw) {
    final result = <String, double>{};
    raw.forEach((key, value) {
      if (value == null) return;
      double? val;
      if (value is num) {
        val = value.toDouble();
      } else if (value is String) {
        val = double.tryParse(value);
      }
      if (val == null) return;
      result[_normalizeKey(key)] = val;
    });
    return result;
  }

  // Normalize a saved MeasurementModel → canonical Map<String, double>
  Map<String, double> _normalizeModel(MeasurementModel model) {
    final result = <String, double>{};
    model.measurements.forEach((key, mv) {
      result[_normalizeKey(key)] = mv.value;
    });
    return result;
  }

  // -----------------------------------------------------------------------
  // SAVE — persists to Firebase via MeasurementProvider so Recent Activity
  // updates instantly everywhere.
  // -----------------------------------------------------------------------
  Future<void> _saveMeasurements() async {
    if (_isSaved || _isSaving) return;
    setState(() => _isSaving = true);

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _isSaving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please log in to save measurements.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    // Convert to Map<String, MeasurementValue>
    final normalized = normalizeMeasurements(widget.measurements);
    final measurementValues = normalized.map(
      (k, v) => MapEntry(k, MeasurementValue(value: v, unit: 'cm')),
    );

    final provider = context.read<MeasurementProvider>();
    final ok = await provider.saveManualMeasurement(
      userId: uid,
      gender: 'unspecified',
      measurements: measurementValues,
      source: MeasurementSource.ai,
    );

    if (!mounted) return;
    setState(() {
      _isSaving = false;
      _isSaved = ok;
    });

    if (ok) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to save measurements.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // -----------------------------------------------------------------------
  // COMPARE — bottom sheet listing all saved measurements
  // -----------------------------------------------------------------------
  void _showCompareSheet() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      final provider = context.read<MeasurementProvider>();
      // Make sure list is populated (loads all history)
      if (provider.measurements.isEmpty) {
        provider.loadMeasurements(uid);
      }
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _CompareSheet(
        currentMeasurements: normalizeMeasurements(widget.measurements),
        onSelected: (model) {
          Navigator.pop(ctx);
          _showComparisonDialog(model);
        },
      ),
    );
  }

  // -----------------------------------------------------------------------
  // COMPARISON DIALOG
  // -----------------------------------------------------------------------
  void _showComparisonDialog(MeasurementModel previous) {
    final current = normalizeMeasurements(widget.measurements);
    final prev = _normalizeModel(previous);

    // Build the diff list by iterating over ALL canonical keys.
    // A row is shown whenever at least one side has a value.
    // This means we NEVER silently drop a measurement due to key mismatch.
    final diffs = <_DiffEntry>[];
    for (final key in _canonicalKeys) {
      final currVal = current[key];
      final prevVal = prev[key];
      if (currVal == null && prevVal == null) continue; // truly absent
      diffs.add(_DiffEntry(
        label: _label(key),
        current: currVal,
        previous: prevVal,
        diff: (currVal ?? 0.0) - (prevVal ?? 0.0),
      ));
    }
    // Also surface any non-canonical key that only the previous scan has
    prev.forEach((key, prevVal) {
      if (_canonicalKeys.contains(key)) return; // already handled
      final currVal = current[key];
      diffs.add(_DiffEntry(
        label: _label(key),
        current: currVal,
        previous: prevVal,
        diff: (currVal ?? 0.0) - prevVal,
      ));
    });

    showDialog(
      context: context,
      builder: (_) => _ComparisonDialog(
        previousDate: previous.createdAt,
        diffs: diffs,
        unitLabel: _unitLabel(),
        useInches: useInches,
      ),
    );
  }

  String _formatDate(DateTime d) {
    final months = [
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
    return '${d.day} ${months[d.month - 1]} ${d.year}';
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
      _Item('shoulder',   Icons.straighten),
      _Item('chest',      Icons.fitness_center),
      _Item('waist',      Icons.accessibility_new),
      _Item('hips',       Icons.accessibility),
      _Item('inseam',     Icons.compress),
      _Item('bicep',      Icons.accessibility_new),
      _Item('thigh',      Icons.directions_walk),
      _Item('leg_length', Icons.straighten),
      _Item('leg_waist',  Icons.straighten),
      _Item('seat',       Icons.chair),
      _Item('knee',       Icons.straighten),
      _Item('bottom',     Icons.straighten),
      _Item('height',     Icons.height),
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
                  final double? rawVal = m[item.key];
                  final val = _toDisplayCm(rawVal);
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

            // ── Bottom action bar ──────────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.spacingXL,
                AppConstants.spacingL,
                AppConstants.spacingXL,
                AppConstants.spacingXL,
              ),
              decoration: BoxDecoration(
                color: AppTheme.white,
                boxShadow: AppTheme.cardShadow,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Save button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Icon(_isSaved ? Icons.check_circle : Icons.save),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            _isSaved ? AppTheme.success : AppTheme.primaryBlue,
                        foregroundColor: AppTheme.white,
                        padding: const EdgeInsets.symmetric(
                          vertical: AppConstants.spacingM,
                        ),
                      ),
                      onPressed:
                          _isSaved || _isSaving ? null : _saveMeasurements,
                      label: Text(
                        _isSaved ? 'Saved!' : 'Save Measurements',
                      ),
                    ),
                  ),

                  const SizedBox(height: AppConstants.spacingM),

                  // Compare button
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.compare_arrows),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryBlue,
                        side: const BorderSide(
                          color: AppTheme.primaryBlue,
                          width: 1.5,
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: AppConstants.spacingM,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppConstants.radiusM),
                        ),
                      ),
                      onPressed: _showCompareSheet,
                      label: const Text('Compare With Other Measurements'),
                    ),
                  ),
                ],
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
      case 'thigh':      return 'Thigh';
      case 'leg_length':  return 'Leg Length';
      case 'leg_waist':   return 'Leg Waist';
      case 'seat':        return 'Seat';
      case 'knee':        return 'Knee';
      case 'bottom':      return 'Bottom';
      case 'height':      return 'Height';
      default:
        return key.split('_')
            .map((w) => w[0].toUpperCase() + w.substring(1))
            .join(' ');
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Supporting data class  (nullable current/previous means one side is absent)
// ─────────────────────────────────────────────────────────────────────────────
class _DiffEntry {
  final String label;
  final double? current; // null → not measured this session
  final double? previous; // null → not present in selected scan
  final double diff; // 0 when either side is absent
  const _DiffEntry({
    required this.label,
    required this.current,
    required this.previous,
    required this.diff,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Compare Bottom Sheet
// ─────────────────────────────────────────────────────────────────────────────
class _CompareSheet extends StatelessWidget {
  final Map<String, double> currentMeasurements;
  final void Function(MeasurementModel) onSelected;

  const _CompareSheet({
    required this.currentMeasurements,
    required this.onSelected,
  });

  String _fmtDate(DateTime d) {
    const months = [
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
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  String _sourceLabel(MeasurementSource s) {
    switch (s) {
      case MeasurementSource.ai:
        return 'AI Scan';
      case MeasurementSource.ocr:
        return 'OCR Scan';
      case MeasurementSource.manual:
        return 'Manual Entry';
    }
  }

  IconData _sourceIcon(MeasurementSource s) {
    switch (s) {
      case MeasurementSource.ai:
        return Icons.auto_awesome;
      case MeasurementSource.ocr:
        return Icons.camera_alt;
      case MeasurementSource.manual:
        return Icons.edit;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<MeasurementProvider>(
      builder: (context, mp, _) {
        // Use full history list; fall back to recent if history not loaded yet
        final list = mp.measurements.isNotEmpty
            ? mp.measurements
            : mp.recentMeasurements;

        return Container(
          decoration: const BoxDecoration(
            color: AppTheme.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppConstants.radiusXL),
            ),
          ),
          padding: const EdgeInsets.only(bottom: AppConstants.spacingXL),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Container(
                margin: const EdgeInsets.symmetric(
                  vertical: AppConstants.spacingM,
                ),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.accentLightGray,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Header
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spacingXL,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.compare_arrows,
                        color: AppTheme.primaryBlue),
                    const SizedBox(width: AppConstants.spacingM),
                    Text('Select a Previous Measurement', style: AppTheme.h3),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spacingM),
              const Divider(height: 1),

              // List
              if (mp.isHistoryLoading || mp.isLoading)
                const Padding(
                  padding: EdgeInsets.all(AppConstants.spacingXXL),
                  child: CircularProgressIndicator(),
                )
              else if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppConstants.spacingXXL),
                  child: Column(
                    children: [
                      Icon(Icons.history_toggle_off,
                          size: AppConstants.iconXL,
                          color: AppTheme.accentLightGray),
                      const SizedBox(height: AppConstants.spacingM),
                      Text('No saved measurements found.',
                          style: AppTheme.bodyMedium),
                    ],
                  ),
                )
              else
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.5,
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(
                      vertical: AppConstants.spacingS,
                    ),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (ctx, i) {
                      final m = list[i];
                      // Build a quick preview (first 2 measurements)
                      final preview = m.measurements.entries
                          .take(2)
                          .map((e) =>
                              '${e.key.replaceAll("_cm", "")}: ${e.value.value.toStringAsFixed(1)} cm')
                          .join('  •  ');

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppConstants.spacingXL,
                          vertical: AppConstants.spacingXS,
                        ),
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryBlue.withOpacity(0.1),
                            borderRadius:
                                BorderRadius.circular(AppConstants.radiusM),
                          ),
                          child: Icon(
                            _sourceIcon(m.source),
                            color: AppTheme.primaryBlue,
                            size: AppConstants.iconM,
                          ),
                        ),
                        title: Text(
                          _fmtDate(m.createdAt),
                          style: AppTheme.bodyLarge.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _sourceLabel(m.source),
                              style: AppTheme.bodySmall.copyWith(
                                color: AppTheme.primaryBlue,
                              ),
                            ),
                            if (preview.isNotEmpty)
                              Text(preview, style: AppTheme.bodySmall),
                          ],
                        ),
                        trailing: const Icon(Icons.chevron_right,
                            color: AppTheme.primaryBlue),
                        onTap: () => onSelected(m),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Comparison Dialog
// ─────────────────────────────────────────────────────────────────────────────
class _ComparisonDialog extends StatelessWidget {
  final DateTime previousDate;
  final List<_DiffEntry> diffs;
  final String unitLabel;
  final bool useInches;

  const _ComparisonDialog({
    required this.previousDate,
    required this.diffs,
    required this.unitLabel,
    required this.useInches,
  });

  double _convert(double cm) => useInches ? cm / 2.54 : cm;

  String _fmtDate(DateTime d) {
    const months = [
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
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusL),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingXL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title row
            Row(
              children: [
                const Icon(Icons.compare_arrows, color: AppTheme.primaryBlue),
                const SizedBox(width: AppConstants.spacingM),
                Expanded(
                  child: Text('Measurement Comparison', style: AppTheme.h3),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),

            // Sub-label
            Text(
              'vs ${_fmtDate(previousDate)}',
              style: AppTheme.bodySmall.copyWith(
                color: AppTheme.textGray,
              ),
            ),
            const SizedBox(height: AppConstants.spacingM),
            const Divider(),
            const SizedBox(height: AppConstants.spacingXS),

            // Column headers
            Row(
              children: [
                const Expanded(
                  flex: 3,
                  child: Text(''),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Now',
                    style: AppTheme.bodySmall.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryBlue,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Before',
                    style: AppTheme.bodySmall.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textGray,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Change',
                    style: AppTheme.bodySmall.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spacingXS),

            // Rows (scrollable if many)
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.45,
              ),
              child: diffs.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(AppConstants.spacingL),
                      child: Center(
                        child: Text(
                          'No matching measurements to compare.',
                          style: AppTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: diffs.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1, thickness: 0.5),
                      itemBuilder: (_, i) {
                        final d = diffs[i];
                        // Only compute change color when BOTH sides are present
                        final bothPresent =
                            d.current != null && d.previous != null;
                        final diffDisplay =
                            bothPresent ? _convert(d.diff) : 0.0;
                        final sign = diffDisplay >= 0 ? '+' : '';
                        final diffColor = !bothPresent
                            ? AppTheme.textGray
                            : diffDisplay == 0
                                ? AppTheme.textGray
                                : diffDisplay > 0
                                    ? const Color(0xFFE53E3E) // red = increased
                                    : AppTheme.success; // green = decreased

                        String _fmt(double? v) => v != null
                            ? '${_convert(v).toStringAsFixed(1)} $unitLabel'
                            : '—';

                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppConstants.spacingS,
                          ),
                          child: Row(
                            children: [
                              // Label
                              Expanded(
                                flex: 3,
                                child: Text(
                                  d.label,
                                  style: AppTheme.bodyMedium.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              // Current
                              Expanded(
                                flex: 2,
                                child: Text(
                                  _fmt(d.current),
                                  style: AppTheme.bodyMedium.copyWith(
                                    color: d.current != null
                                        ? AppTheme.primaryBlue
                                        : AppTheme.textGray,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              // Previous
                              Expanded(
                                flex: 2,
                                child: Text(
                                  _fmt(d.previous),
                                  style: AppTheme.bodyMedium.copyWith(
                                    color: AppTheme.textGray,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              // Diff
                              Expanded(
                                flex: 2,
                                child: Text(
                                  !bothPresent
                                      ? '—'
                                      : diffDisplay == 0
                                          ? '0'
                                          : '$sign${diffDisplay.toStringAsFixed(1)}',
                                  style: AppTheme.bodyMedium.copyWith(
                                    color: diffColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),

            const SizedBox(height: AppConstants.spacingM),
            const Divider(),
            const SizedBox(height: AppConstants.spacingXS),

            // Legend
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _LegendDot(color: AppTheme.success),
                const SizedBox(width: 4),
                Text('Decreased', style: AppTheme.bodySmall),
                const SizedBox(width: AppConstants.spacingL),
                _LegendDot(color: const Color(0xFFE53E3E)),
                const SizedBox(width: 4),
                Text('Increased', style: AppTheme.bodySmall),
              ],
            ),

            const SizedBox(height: AppConstants.spacingM),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryBlue,
                  foregroundColor: AppTheme.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConstants.radiusM),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  const _LegendDot({required this.color});
  @override
  Widget build(BuildContext context) => Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Reusable small widgets
// ─────────────────────────────────────────────────────────────────────────────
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
