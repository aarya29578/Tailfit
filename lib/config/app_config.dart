/// API Configuration
///
/// IMPORTANT: Update these values with your actual backend URLs before deployment
class AppConfig {
  // Backend API URL
  // For local development: 'http://localhost:8000/api' or 'http://10.0.2.2:8000/api' (Android emulator)
  // For production: 'https://your-domain.com/api'
  static const String apiBaseUrl = 'https://your-backend-url.com/api';

  // Firebase configuration is in google-services.json (Android) and GoogleService-Info.plist (iOS)

  // Reference object dimensions (in centimeters)
  static const Map<String, Map<String, double>> referenceObjectDimensions = {
    'credit_card': {
      'width': 8.56,
      'height': 5.398,
    },
    'a4_paper': {
      'width': 21.0,
      'height': 29.7,
    },
    'marker_card': {
      'width': 10.0,
      'height': 10.0,
    },
  };

  // Measurement tolerance (cm) for comparison
  static const double measurementTolerance = 2.0;

  // API timeout duration
  static const Duration apiTimeout = Duration(seconds: 30);

  // Maximum image file size (bytes) - 10MB
  static const int maxImageSize = 10 * 1024 * 1024;

  // Supported image formats
  static const List<String> supportedImageFormats = ['jpg', 'jpeg', 'png'];

  // OCR confidence threshold
  static const double ocrConfidenceThreshold = 0.7;

  // App version
  static const String appVersion = '1.0.0';

  // App name
  static const String appName = 'TailrFit';
}
