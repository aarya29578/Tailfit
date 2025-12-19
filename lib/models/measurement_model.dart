class MeasurementResult {
  final Map<String, dynamic> measurements;
  final Map<String, dynamic> confidence;
  final double? scaleMmPerPixel;
  final Map<String, dynamic>? meta;

  MeasurementResult({
    required this.measurements,
    required this.confidence,
    this.scaleMmPerPixel,
    this.meta,
  });

  factory MeasurementResult.fromJson(Map<String, dynamic> json) {
    return MeasurementResult(
      measurements: Map<String, dynamic>.from(json['measurements'] ?? {}),
      confidence: Map<String, dynamic>.from(json['confidence'] ?? {}),
      scaleMmPerPixel: json['scale_mm_per_pixel'] != null
          ? (json['scale_mm_per_pixel'] as num).toDouble()
          : null,
      meta:
          json['meta'] != null ? Map<String, dynamic>.from(json['meta']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'measurements': measurements,
      'confidence': confidence,
      'scale_mm_per_pixel': scaleMmPerPixel,
      'meta': meta,
    };
  }
}

class MeasurementModel {
  final String id;
  final String userId;
  final String gender;
  final String referenceObject; // 'credit_card', 'a4_paper', 'marker_card'
  final Map<String, MeasurementValue> measurements;
  final Map<String, MeasurementValue>? manualMeasurements;
  final String? imageUrl;
  final String? pdfUrl;
  final DateTime createdAt;
  final MeasurementSource source; // 'ai', 'manual', 'ocr'

  MeasurementModel({
    required this.id,
    required this.userId,
    required this.gender,
    required this.referenceObject,
    required this.measurements,
    this.manualMeasurements,
    this.imageUrl,
    this.pdfUrl,
    required this.createdAt,
    required this.source,
  });

  factory MeasurementModel.fromJson(Map<String, dynamic> json) {
    return MeasurementModel(
      id: json['id'] as String,
      userId: json['userId'] as String,
      gender: json['gender'] as String,
      referenceObject: json['referenceObject'] as String,
      measurements: (json['measurements'] as Map<String, dynamic>).map(
        (key, value) => MapEntry(key, MeasurementValue.fromJson(value)),
      ),
      manualMeasurements: json['manualMeasurements'] != null
          ? (json['manualMeasurements'] as Map<String, dynamic>).map(
              (key, value) => MapEntry(key, MeasurementValue.fromJson(value)),
            )
          : null,
      imageUrl: json['imageUrl'] as String?,
      pdfUrl: json['pdfUrl'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      source: MeasurementSource.values.firstWhere(
        (e) => e.toString() == 'MeasurementSource.${json['source']}',
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'gender': gender,
      'referenceObject': referenceObject,
      'measurements':
          measurements.map((key, value) => MapEntry(key, value.toJson())),
      'manualMeasurements': manualMeasurements
          ?.map((key, value) => MapEntry(key, value.toJson())),
      'imageUrl': imageUrl,
      'pdfUrl': pdfUrl,
      'createdAt': createdAt.toIso8601String(),
      'source': source.toString().split('.').last,
    };
  }
}

class MeasurementValue {
  final double value;
  final String unit;
  final double? confidence;

  MeasurementValue({
    required this.value,
    required this.unit,
    this.confidence,
  });

  factory MeasurementValue.fromJson(Map<String, dynamic> json) {
    return MeasurementValue(
      value: (json['value'] as num).toDouble(),
      unit: json['unit'] as String,
      confidence: json['confidence'] != null
          ? (json['confidence'] as num).toDouble()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'value': value,
      'unit': unit,
      'confidence': confidence,
    };
  }
}

enum MeasurementSource {
  ai,
  manual,
  ocr,
}

// Gender-specific measurement fields
class MeasurementFields {
  static const List<String> male = [
    'shoulder_width',
    'chest',
    'waist',
    'hips',
    'neck',
    'sleeve_length',
    'shirt_length',
    'inseam',
  ];

  static const List<String> female = [
    'shoulder_width',
    'bust',
    'under_bust',
    'waist',
    'hips',
    'sleeve_length',
    'dress_length',
    'inseam',
  ];

  static List<String> getFieldsForGender(String gender) {
    return gender.toLowerCase() == 'male' ? male : female;
  }

  static Map<String, String> fieldLabels = {
    'shoulder_width': 'Shoulder Width',
    'chest': 'Chest',
    'bust': 'Bust',
    'under_bust': 'Under Bust',
    'waist': 'Waist',
    'hips': 'Hips',
    'neck': 'Neck',
    'sleeve_length': 'Sleeve Length',
    'shirt_length': 'Shirt Length',
    'dress_length': 'Dress Length',
    'inseam': 'Inseam',
  };
}
