# TailrFit - AI Body Measurement App

## 🎯 Overview
TailrFit is an AI-powered body measurement application that uses your phone camera and a reference object (credit card, A4 paper, or marker card) to accurately measure body dimensions without requiring height or camera distance inputs.

## ✨ Features

### Core Features
1. **AI Body Measurement**
   - Uses phone camera with reference object
   - FastAPI + OpenCV + MediaPipe backend
   - Real-time pose detection
   - Pixel-to-cm scaling
   - Confidence scores for each measurement

2. **Gender-Specific Measurements**
   - Male: Shoulder, Chest, Waist, Hips, Neck, Sleeve Length, Shirt Length, Inseam
   - Female: Shoulder, Bust, Under Bust, Waist, Hips, Sleeve Length, Dress Length, Inseam

3. **Reference Objects**
   - Credit Card (8.56 x 5.398 cm)
   - A4 Paper (21.0 x 29.7 cm)
   - Marker Card (10.0 x 10.0 cm)

4. **Manual Measurement Entry**
   - Form-based manual entry
   - Compare AI vs Manual measurements
   - Tolerance-based analysis
   - Highlight discrepancies

5. **OCR for Handwritten Notes**
   - Capture tailor's handwritten measurements
   - Extract text using Tesseract/PaddleOCR
   - Parse measurements automatically
   - Compare with AI results

6. **Measurement History**
   - Store all measurements
   - Firebase Firestore database
   - View past measurements
   - Track changes over time

7. **PDF Export**
   - Professional measurement reports
   - Include AI and manual measurements
   - Comparison analysis
   - Customer information

8. **User Authentication**
   - Firebase Auth (Email/Password)
   - Secure user profiles
   - Profile customization
   - Gender and unit preferences

9. **Image Quality Validation**
   - Lighting checks
   - Blur detection
   - Alignment verification
   - Real-time feedback

10. **Cloud Storage**
    - Firebase Storage for images
    - Secure file uploads
    - PDF storage
    - Access control

## 🏗️ Architecture

### Frontend (Flutter)
```
lib/
├── config/
│   └── app_config.dart          # API URLs, constants
├── core/
│   ├── theme/
│   │   └── app_theme.dart       # Colors, typography
│   └── constants/
│       └── app_constants.dart    # Spacing, sizes
├── models/
│   ├── user_model.dart          # User data structure
│   └── measurement_model.dart    # Measurement data structure
├── services/
│   ├── firebase_service.dart    # Auth, Firestore, Storage
│   ├── api_service.dart         # Backend API calls
│   ├── pdf_service.dart         # PDF generation
│   ├── ocr_service.dart         # Text recognition
│   └── camera_service.dart      # Camera operations
├── providers/
│   ├── auth_provider.dart       # Authentication state
│   └── measurement_provider.dart # Measurement state
├── widgets/
│   ├── custom_button.dart       # Reusable buttons
│   ├── custom_card.dart         # Card components
│   └── custom_input.dart        # Form inputs
├── screens/
│   ├── splash_screen.dart       # App launch
│   ├── onboarding_screen.dart   # First-time setup
│   ├── login_screen.dart        # Sign in
│   ├── register_screen.dart     # Sign up
│   ├── otp_screen.dart          # Verification
│   ├── profile_setup_screen.dart # Gender, units
│   ├── home_screen.dart         # Dashboard
│   ├── reference_object_screen.dart # Object selection
│   ├── guided_capture_screen.dart # Camera with guides
│   ├── processing_screen.dart   # AI processing
│   ├── measurement_results_screen.dart # Results
│   ├── detailed_measurements_screen.dart # Full table
│   ├── manual_entry_screen.dart # Manual form
│   ├── ocr_scan_screen.dart     # Image capture
│   ├── ocr_review_screen.dart   # OCR results
│   ├── history_screen.dart      # Past measurements
│   ├── settings_screen.dart     # User settings
│   └── pdf_preview_screen.dart  # Export preview
└── main.dart                    # App entry point
```

### Backend (Python FastAPI)
```
tailrfit_backend/
├── main.py                      # FastAPI application
├── requirements.txt             # Python dependencies
├── .env                         # Environment variables
└── models/
    ├── pose_detection.py        # MediaPipe integration
    ├── object_detection.py      # Reference object detection
    ├── measurement_calculator.py # Body measurements
    └── ocr_processor.py         # Text extraction
```

## 🛠️ Tech Stack

### Mobile App
- **Framework**: Flutter 3.x
- **Language**: Dart
- **State Management**: Provider
- **Authentication**: Firebase Auth
- **Database**: Cloud Firestore
- **Storage**: Firebase Storage
- **Camera**: camera package
- **ML**: Google ML Kit (Pose Detection, OCR)
- **PDF**: pdf, printing packages

### Backend
- **Framework**: FastAPI (Python 3.11+)
- **Computer Vision**: OpenCV
- **Pose Detection**: MediaPipe
- **OCR**: Tesseract / PaddleOCR
- **Image Processing**: NumPy, Pillow
- **Authentication**: Firebase Admin SDK

### Infrastructure
- **Hosting**: Firebase Hosting / Render / DigitalOcean
- **Database**: Cloud Firestore
- **Storage**: Firebase Storage
- **API**: RESTful API

## 📦 Installation

### Prerequisites
- Flutter SDK (>=3.0.0)
- Python 3.11+
- Firebase Project
- Android Studio / Xcode

### Flutter App Setup

1. **Clone Repository**
```bash
git clone <repository-url>
cd tailrfit_app
```

2. **Install Dependencies**
```bash
flutter pub get
```

3. **Firebase Setup**
   - Create Firebase project
   - Download `google-services.json` (Android) → `android/app/`
   - Download `GoogleService-Info.plist` (iOS) → `ios/Runner/`
   - Enable Authentication, Firestore, Storage

4. **Update Configuration**
   - Edit `lib/config/app_config.dart`
   - Set `apiBaseUrl` to your backend URL

5. **Run App**
```bash
flutter run
```

### Backend Setup

See [BACKEND_SETUP.md](BACKEND_SETUP.md) for detailed instructions.

Quick start:
```bash
cd tailrfit_backend
python -m venv venv
source venv/bin/activate  # Windows: venv\Scripts\activate
pip install -r requirements.txt
uvicorn main:app --reload
```

## 🚀 Usage

### 1. Registration & Setup
- Sign up with email/password
- Select gender (male/female)
- Choose measurement units (cm/inches)

### 2. Take Measurements
- Select reference object
- Follow on-screen guidance
- Capture photo
- Wait for AI processing
- View results with confidence scores

### 3. Manual Entry
- Navigate to Manual Entry
- Fill measurement form
- Save for comparison

### 4. OCR Scan
- Take photo of handwritten notes
- Review extracted measurements
- Compare with AI results

### 5. View History
- Access past measurements
- Compare over time
- Export to PDF

### 6. Export Report
- Generate PDF report
- Includes all measurements
- Professional format
- Share via email/print

## 🎨 Design System

### Colors
- **Royal Blue**: #4A5FE6 (Primary actions)
- **Cool Mint**: #B9FFF8 (Secondary actions)
- **Warm Yellow**: #FFD369 (Accents, highlights)
- **Light Gray**: #F5F5F5 (Backgrounds)

### Typography
- Clean sans-serif font family
- 6 text styles: h1, h2, h3, bodyLarge, bodyMedium, bodySmall

### Spacing
- 4px grid system
- 7 spacing levels: XS, S, M, L, XL, XXL, XXXL

### Components
- Primary & Secondary buttons
- Custom input fields
- Action cards
- Selectable cards
- Custom cards

## 📱 Screens

1. **Splash** - App launch animation
2. **Onboarding** - 3-slide introduction
3. **Login** - Email/password sign in
4. **Register** - Account creation
5. **OTP** - Verification code
6. **Profile Setup** - Gender and units
7. **Home** - Dashboard with quick actions
8. **Reference Object** - Select calibration object
9. **Guided Capture** - Camera with overlay
10. **Processing** - AI measurement progress
11. **Results** - Measurement display
12. **Detailed** - Full measurement table
13. **Manual Entry** - Manual measurement form
14. **OCR Scan** - Capture handwritten notes
15. **OCR Review** - Review extracted data
16. **History** - Past measurements list
17. **Settings** - Profile and preferences
18. **PDF Preview** - Export preview

## 🔒 Security

- Firebase Authentication for user management
- Secure API endpoints
- Environment variables for sensitive data
- File access control
- HTTPS only in production

## 🧪 Testing

```bash
# Run Flutter tests
flutter test

# Run backend tests
pytest

# Test API endpoints
curl http://localhost:8000/health
```

## 📊 API Endpoints

### Measurement
- `POST /api/measure` - Process body measurement
- `POST /api/validate-image` - Check image quality
- `POST /api/compare-measurements` - Compare AI vs Manual

### OCR
- `POST /api/ocr/extract` - Extract text from image
- `POST /api/ocr/parse-measurements` - Parse measurements

### Health
- `GET /health` - API health check

## 🚢 Deployment

### Mobile App
```bash
# Android
flutter build apk --release

# iOS
flutter build ios --release
```

### Backend
- **Render**: Connect GitHub, auto-deploy
- **DigitalOcean**: Deploy to Droplet with Nginx
- **Firebase**: Cloud Functions for serverless

## 📝 Environment Variables

Create `.env` in backend:
```
FIREBASE_API_KEY=your_key
FIREBASE_PROJECT_ID=your_project
API_URL=http://localhost:8000/api
```

## 🤝 Contributing

1. Fork the repository
2. Create feature branch
3. Commit changes
4. Push to branch
5. Create Pull Request

## 📄 License

[Add your license here]

## 👥 Team

[Add team members]

## 📞 Support

For issues or questions:
- Email: support@tailrfit.com
- GitHub Issues: [repository]/issues

## 🗺️ Roadmap

- [ ] iOS release
- [ ] Multi-language support
- [ ] 3D body visualization
- [ ] Size recommendations
- [ ] Integration with e-commerce
- [ ] Clothing fit predictions

## 📈 Version History

### v1.0.0 (Current)
- Initial release
- AI body measurements
- Manual entry
- OCR scanning
- Firebase integration
- PDF export
- User authentication
- Measurement history

---

Built with ❤️ using Flutter and FastAPI
