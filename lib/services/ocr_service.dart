import '../models/measurement_model.dart';

/// Lightweight OCR stub used when `google_mlkit_text_recognition` is not available.
/// For production, replace with a proper ML Kit implementation.
class OcrService {
  Future<String> extractTextFromImage(String imagePath) async {
    // Fallback: no local OCR available. Return empty string.
    return '';
  }

  Future<Map<String, MeasurementValue>> parseMeasurementsFromText(
    String text,
    String gender,
  ) async {
    // Very simple heuristic parser using MeasurementFields (reuse existing logic where possible)
    try {
      Map<String, MeasurementValue> measurements = {};
      List<String> expectedFields =
          MeasurementFields.getFieldsForGender(gender);

      final patterns = {
        'shoulder_width':
            RegExp(r'shoulder[:\s]*(\d+\.?\d*)', caseSensitive: false),
        'chest': RegExp(r'chest[:\s]*(\d+\.?\d*)', caseSensitive: false),
        'waist': RegExp(r'waist[:\s]*(\d+\.?\d*)', caseSensitive: false),
        'hips': RegExp(r'hips?[:\s]*(\d+\.?\d*)', caseSensitive: false),
      };

      for (String field in expectedFields) {
        if (patterns.containsKey(field)) {
          final m = patterns[field]!.firstMatch(text);
          if (m != null) {
            final value = double.tryParse(m.group(1) ?? '');
            if (value != null) {
              measurements[field] =
                  MeasurementValue(value: value, unit: 'cm', confidence: 0.7);
            }
          }
        }
      }

      return measurements;
    } catch (e) {
      throw Exception('Failed to parse measurements: ${e.toString()}');
    }
  }

  void dispose() {}
}
