# TailrFit Quick Start Guide

## 🚀 Getting Started in 3 Steps

### Step 1: Install Dependencies
Open your terminal in the project directory and run:
```bash
flutter pub get
```

### Step 2: Run the App
Start the app on your connected device or emulator:
```bash
flutter run
```

### Step 3: Explore the App
The app will start with the Splash Screen and guide you through:
- Onboarding slides
- Login/Register flow
- Profile setup
- Main dashboard

## 📱 Screen Navigation Map

```
Splash Screen (/)
    ↓
Onboarding (/onboarding)
    ↓
Login (/login) ←→ Register (/register)
    ↓                    ↓
    └─────→ OTP (/otp) ←┘
              ↓
    Profile Setup (/profile-setup)
              ↓
    ═══════════════════════════════════
    ║      Home Dashboard (/home)     ║
    ═══════════════════════════════════
         ↓           ↓           ↓
    Start        OCR Scan    Manual Entry
    Measure      (/ocr-scan)  (/manual-entry)
         ↓           ↓
    Reference    Review
    Object       (/ocr-review)
    (/reference-object)
         ↓
    Guided
    Capture
    (/guided-capture)
         ↓
    Processing
    (/processing)
         ↓
    Results
    (/results)
         ↓           ↓
    Detailed    PDF Preview
    List        (/pdf-preview)
    (/detailed-measurements)

    Other Screens:
    - History (/history)
    - Settings (/settings)
```

## 🎨 Brand Colors Reference

```dart
Primary Blue:    #3559E0  (RGB: 53, 89, 224)
Cool Mint:       #B9FFF8  (RGB: 185, 255, 248)
Warm Yellow:     #FFD369  (RGB: 255, 211, 105)
Light Gray:      #F5F5F5  (RGB: 245, 245, 245)
```

## 🛠️ Common Commands

### Development
```bash
# Run in debug mode
flutter run

# Run with hot reload
flutter run --hot

# Run on specific device
flutter devices
flutter run -d <device-id>
```

### Build
```bash
# Build APK (Android)
flutter build apk

# Build App Bundle (Android)
flutter build appbundle

# Build iOS
flutter build ios

# Build for Web
flutter build web
```

### Code Quality
```bash
# Analyze code
flutter analyze

# Format code
flutter format lib/

# Run tests (when implemented)
flutter test
```

## 📦 Key Files

| File | Purpose |
|------|---------|
| `lib/main.dart` | App entry point & routing |
| `lib/core/theme/app_theme.dart` | Colors, text styles, theme |
| `lib/core/constants/app_constants.dart` | Spacing, radii, constants |
| `lib/widgets/` | Reusable UI components |
| `lib/screens/` | All app screens |
| `pubspec.yaml` | Dependencies & assets |

## 🔧 Troubleshooting

### Issue: App not building
```bash
# Clean and rebuild
flutter clean
flutter pub get
flutter run
```

### Issue: Hot reload not working
```bash
# Restart app with 'R' in terminal or
flutter run --hot
```

### Issue: Dependencies error
```bash
# Update dependencies
flutter pub upgrade
```

## 💡 Tips for Development

1. **Use Hot Reload**: Press `r` in terminal to hot reload, `R` to hot restart
2. **Debug UI**: Use Flutter DevTools for UI debugging
3. **Check Logs**: Watch terminal output for errors
4. **Test on Real Device**: Always test on real devices for best experience
5. **Follow Design System**: Use AppTheme and AppConstants for consistency

## 📚 Learn More

- [Flutter Documentation](https://docs.flutter.dev/)
- [Dart Language Tour](https://dart.dev/guides/language/language-tour)
- [Material Design Guidelines](https://material.io/design)

## 🎯 Next Steps

1. ✅ Explore all 16 screens
2. ✅ Customize theme colors if needed
3. ⬜ Add camera functionality
4. ⬜ Integrate AI/ML models
5. ⬜ Add backend integration
6. ⬜ Implement data persistence
7. ⬜ Add unit tests
8. ⬜ Prepare for production

---

**Happy Coding! 🚀**
