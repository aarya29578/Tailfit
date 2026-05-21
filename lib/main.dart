import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';

// Theme
import 'core/theme/app_theme.dart';

// Screens
import 'screens/splash_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/otp_screen.dart';
import 'screens/profile_setup_screen.dart';
import 'screens/home_screen.dart';
import 'screens/reference_object_screen.dart';
import 'screens/reference_capture_screen.dart';
import 'screens/guided_capture_screen.dart';
import 'screens/height_input_screen.dart';
import 'screens/processing_screen.dart';
import 'screens/measurement_results_screen.dart';
import 'screens/detailed_measurements_screen.dart';
import 'screens/manual_entry_screen.dart';
import 'screens/ocr_scan_screen.dart';
import 'screens/ocr_review_screen.dart';
import 'screens/history_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/pdf_preview_screen.dart';
import 'screens/profile_screen.dart';

// Services
import 'services/api_service.dart';

// Providers
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/measurement_provider.dart';
import 'providers/settings_provider.dart';
import 'services/http_auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase (optional — skipped if google-services.json is absent)
  try {
    await Firebase.initializeApp();
  } catch (_) {}

  // Load backend URL and restore JWT session if any
  await ApiService.init();
  await HttpAuthService.instance.load();

  // Make status bar transparent
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => MeasurementProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()..load()),
      ],
      child: const TailrFitApp(),
    ),
  );
}

class TailrFitApp extends StatelessWidget {
  const TailrFitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'TailrFit',
      theme: AppTheme.lightTheme,
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/onboarding': (context) => const OnboardingScreen(),
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/otp': (context) => const OtpScreen(),
        '/profile-setup': (context) => const ProfileSetupScreen(),
        '/home': (context) => const HomeScreen(),
        '/reference-object': (context) => const ReferenceObjectScreen(),

        // 🔧 Reference capture
        '/reference-capture': (context) => const ReferenceCaptureScreen(),

        '/guided-capture': (context) => const GuidedCaptureScreen(),

        // Height input before guided capture
        '/height-input': (context) => const HeightInputScreen(),

        // ✅ FIXED: Pass arguments correctly to ProcessingScreen
        '/processing': (context) {
          final args = ModalRoute.of(context)!.settings.arguments;
          return ProcessingScreen(args: args);
        },

        // ✅ FIXED: Results screen receives backend result
        '/results': (context) {
          final result = ModalRoute.of(context)!.settings.arguments;
          return MeasurementResultsScreen(result: result);
        },

        '/detailed-measurements': (context) =>
            const DetailedMeasurementsScreen(),

        '/manual-entry': (context) => const ManualEntryScreen(),
        '/ocr-scan': (context) => const OcrScanScreen(),
        '/ocr-review': (context) => const OcrReviewScreen(),
        '/history': (context) => const HistoryScreen(),
        '/settings': (context) => const SettingsScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/pdf-preview': (context) => const PdfPreviewScreen(),
      },
    );
  }
}
