# TailrFit — AI Body Measurement App

<div align="center">
  <img src="https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/Material_Design-757575?style=for-the-badge&logo=material-design&logoColor=white" alt="Material Design" />
</div>

## 📱 About

TailrFit is a premium AI-powered body measurement application that provides accurate measurements using computer vision technology. The app features a modern, clean UI design inspired by Apple, Notion, and Calm app aesthetics.

## 🎨 Design System

### Brand Colors
- **Primary Blue**: `#3559E0` - Headers, primary buttons, important highlights
- **Cool Mint**: `#B9FFF8` - Backgrounds, cards, supporting sections
- **Warm Yellow**: `#FFD369` - Action buttons, CTAs, progress indicators
- **Light Gray**: `#F5F5F5` - Surface backgrounds, cards, dividers

### Typography
- Font Family: Inter (recommended) or system default
- Clean sans-serif design
- Hierarchical text styles (H1, H2, H3, Body)

### UI Principles
- ✨ Modern, premium, clean, confident
- 📐 Minimal clutter with rounded corners (12-18px)
- 🎯 Consistent spacing (8/12/24 grid system)
- 💫 Soft shadows and smooth animations
- 🎨 Line-based minimalistic icons

## 🚀 Features

### Complete Screen Flow
1. **Splash Screen** - Animated app introduction
2. **Onboarding** - 3-slide tutorial with swipe navigation
3. **Authentication**
   - Login with email/password
   - Registration with validation
   - OTP verification
   - Social login options (Google, Apple)
4. **Profile Setup** - Gender, height, and unit preferences
5. **Dashboard** - Quick access to all features
6. **Measurement Capture**
   - Reference object selection (Credit Card, A4 Paper, Marker)
   - Guided photo capture with silhouette overlay
   - AI processing with progress tracking
7. **Results & Review**
   - Measurement results with confidence scores
   - Detailed measurement list
   - Manual entry option
   - OCR scan from images
8. **History** - Past measurements tracking
9. **Settings** - Profile, preferences, data privacy
10. **PDF Export** - Professional measurement reports

## 📂 Project Structure

```
lib/
├── core/
│   ├── theme/
│   │   └── app_theme.dart          # Brand colors & theme
│   └── constants/
│       └── app_constants.dart      # Design tokens & constants
├── widgets/
│   ├── custom_button.dart          # Reusable button components
│   ├── custom_card.dart            # Card components
│   └── custom_input.dart           # Input field components
├── screens/
│   ├── splash_screen.dart
│   ├── onboarding_screen.dart
│   ├── login_screen.dart
│   ├── register_screen.dart
│   ├── otp_screen.dart
│   ├── profile_setup_screen.dart
│   ├── home_screen.dart
│   ├── reference_object_screen.dart
│   ├── guided_capture_screen.dart
│   ├── processing_screen.dart
│   ├── measurement_results_screen.dart
│   ├── detailed_measurements_screen.dart
│   ├── manual_entry_screen.dart
│   ├── ocr_scan_screen.dart
│   ├── ocr_review_screen.dart
│   ├── history_screen.dart
│   ├── settings_screen.dart
│   └── pdf_preview_screen.dart
└── main.dart                       # App entry point with routing
```

## 🛠️ Installation

### Prerequisites
- Flutter SDK (>=3.0.0)
- Dart SDK
- Android Studio / VS Code
- iOS: Xcode (for Mac users)

### Steps

1. **Clone the repository**
```bash
git clone <repository-url>
cd tailrfit_app
```

2. **Install dependencies**
```bash
flutter pub get
```

3. **Run the app**
```bash
# For development
flutter run

# For specific device
flutter run -d <device-id>

# For release build
flutter run --release
```

## 📱 Running on Different Platforms

### Android
```bash
flutter run -d android
```

### iOS
```bash
flutter run -d ios
```

### Web
```bash
flutter run -d chrome
```

## 🎯 Key Components

### Custom Widgets

#### PrimaryButton
```dart
PrimaryButton(
  text: 'Continue',
  icon: Icons.arrow_forward,
  onPressed: () {},
  isLoading: false,
)
```

#### ActionCard
```dart
ActionCard(
  icon: Icons.straighten,
  iconColor: AppTheme.primaryBlue,
  title: 'Start Measurement',
  subtitle: 'Capture photos for AI measurement',
  onTap: () {},
)
```

#### CustomInput
```dart
CustomInput(
  label: 'Email',
  hint: 'Enter your email',
  controller: emailController,
  keyboardType: TextInputType.emailAddress,
)
```

## 🎨 Theme Usage

Access theme colors and styles:
```dart
// Colors
AppTheme.primaryBlue
AppTheme.secondaryCoolMint
AppTheme.warmYellow
AppTheme.accentLightGray

// Text Styles
AppTheme.h1
AppTheme.h2
AppTheme.h3
AppTheme.bodyLarge
AppTheme.bodyMedium

// Shadows
AppTheme.cardShadow
AppTheme.softShadow
```

## 📐 Design Guidelines

### Spacing
```dart
AppConstants.spacingXS    // 4.0
AppConstants.spacingS     // 8.0
AppConstants.spacingM     // 12.0
AppConstants.spacingL     // 16.0
AppConstants.spacingXL    // 24.0
AppConstants.spacingXXL   // 32.0
```

### Border Radius
```dart
AppConstants.radiusS      // 8.0
AppConstants.radiusM      // 12.0
AppConstants.radiusL      // 16.0
AppConstants.radiusXL     // 20.0
```

## 🔄 Navigation

The app uses named routes for navigation:
```dart
Navigator.pushNamed(context, '/home');
Navigator.pushReplacementNamed(context, '/login');
Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
```

## 📝 Future Enhancements

- [ ] Camera integration for real photo capture
- [ ] AI/ML model integration for actual measurements
- [ ] OCR functionality for measurement sheet scanning
- [ ] PDF generation and export
- [ ] Cloud sync and backup
- [ ] Multi-language support
- [ ] Dark mode theme
- [ ] Measurement history analytics
- [ ] Social sharing features
- [ ] Integration with fitness apps

## 🤝 Contributing

Contributions are welcome! Please follow these steps:
1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License.

## 👥 Authors

TailrFit Development Team

## 📞 Support

For support, email support@tailrfit.com or join our Slack channel.

---

**Built with ❤️ using Flutter**
