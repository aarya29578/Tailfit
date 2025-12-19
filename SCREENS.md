# TailrFit Screen Details

## Complete Screen Descriptions

### 1. 🚀 Splash Screen (`/`)
**Route**: `/`  
**File**: `splash_screen.dart`

**Features**:
- Gradient background (Blue → Mint)
- TailrFit logo with fade-in animation
- App name and tagline
- Auto-navigates to onboarding after 3 seconds

**Colors**: Primary Blue gradient to Cool Mint

---

### 2. 📖 Onboarding Screen (`/onboarding`)
**Route**: `/onboarding`  
**File**: `onboarding_screen.dart`

**Features**:
- 3-slide horizontal swipe navigation
- Page dot indicators
- Skip button (top right)
- Next/Get Started button
- Slides:
  1. AI-Powered Measurements
  2. Simple Photo Capture
  3. Privacy First

**Navigation**: → Login Screen

---

### 3. 🔐 Login Screen (`/login`)
**Route**: `/login`  
**File**: `login_screen.dart`

**Features**:
- Email & password input fields
- Password visibility toggle
- Forgot password link
- Primary "Sign In" button (Yellow)
- Secondary "Create Account" button
- Social login options (Google, Apple)
- Form validation

**Navigation**: 
- → Home (after login)
- → Register Screen
- → Forgot Password (coming soon)

---

### 4. 📝 Register Screen (`/register`)
**Route**: `/register`  
**File**: `register_screen.dart`

**Features**:
- Full name input
- Email input
- Phone number input
- Password input (with strength)
- Confirm password
- Terms & conditions checkbox
- Form validation
- Back navigation

**Navigation**: → OTP Screen

---

### 5. 🔢 OTP Verification (`/otp`)
**Route**: `/otp`  
**File**: `otp_screen.dart`

**Features**:
- 4-digit OTP input boxes
- Auto-focus next box
- Resend code button
- Timer countdown (optional)
- Clean, centered layout

**Navigation**: → Profile Setup

---

### 6. 👤 Profile Setup (`/profile-setup`)
**Route**: `/profile-setup`  
**File**: `profile_setup_screen.dart`

**Features**:
- Profile photo placeholder
- Gender selection (Male/Female/Other)
- Height input
- Unit preference (cm/in)
- Visual selection cards
- Continue button

**Navigation**: → Home Screen

---

### 7. 🏠 Home/Dashboard (`/home`)
**Route**: `/home`  
**File**: `home_screen.dart`

**Features**:
- Welcome header
- Profile icon (top right)
- Quick action cards:
  - Start Measurement (Blue)
  - OCR Scan (Yellow)
  - Manual Entry (Green)
- Recent activity section
- Tips card with gradient
- Bottom navigation ready

**Navigation**:
- → Reference Object Screen
- → OCR Scan
- → Manual Entry
- → History
- → Settings

---

### 8. 📏 Reference Object Selection (`/reference-object`)
**Route**: `/reference-object`  
**File**: `reference_object_screen.dart`

**Features**:
- 3 selectable reference options:
  1. Credit Card (85.6mm × 53.98mm)
  2. A4 Paper (210mm × 297mm)
  3. Marker Card (printable)
- Large selection cards
- Yellow border on selected
- Info tip at bottom
- Continue button (disabled until selection)

**Navigation**: → Guided Capture

---

### 9. 📸 Guided Capture (`/guided-capture`)
**Route**: `/guided-capture`  
**File**: `guided_capture_screen.dart`

**Features**:
- Full-screen camera preview (placeholder)
- Silhouette overlay guide
- Step indicators (Front/Side/Back)
- Current position highlight
- Capture button (Yellow circle)
- Distance indicator
- Instructions overlay
- Progress tracking

**Navigation**: → Processing Screen (after 3 photos)

---

### 10. ⚙️ Processing Screen (`/processing`)
**Route**: `/processing`  
**File**: `processing_screen.dart`

**Features**:
- Gradient background
- Rotating icon animation
- 3-step progress:
  1. Uploading (Cloud icon)
  2. Analyzing (AI icon)
  3. Validating (Check icon)
- Progress bar
- Step completion indicators
- Auto-navigates when complete

**Navigation**: → Results Screen

---

### 11. 📊 Measurement Results (`/results`)
**Route**: `/results`  
**File**: `measurement_results_screen.dart`

**Features**:
- Success message banner
- Captured photo thumbnails
- Measurement cards with:
  - Name
  - Value (cm)
  - Confidence percentage
  - Edit button
- Color-coded confidence:
  - Green: 90-100%
  - Yellow: 80-89%
  - Red: <80%
- View Detailed Report button
- Done button

**Navigation**:
- → Detailed Measurements
- → Home

---

### 12. 📋 Detailed Measurements (`/detailed-measurements`)
**Route**: `/detailed-measurements`  
**File**: `detailed_measurements_screen.dart`

**Features**:
- Complete measurement table
- Headers: Measurement, AI Value, Confidence
- Color-coded rows
- 10 body measurements
- Confidence legend
- Export PDF button
- Download icon

**Navigation**: → PDF Preview

---

### 13. ✏️ Manual Entry (`/manual-entry`)
**Route**: `/manual-entry`  
**File**: `manual_entry_screen.dart`

**Features**:
- 8 measurement input fields
- Help icon for each measurement
- Unit suffix (cm)
- Info banner at top
- Measurement guide dialogs
- Save button
- Clear all button
- Form validation

**Navigation**: → Home (after save)

---

### 14. 🔍 OCR Scan (`/ocr-scan`)
**Route**: `/ocr-scan`  
**File**: `ocr_scan_screen.dart`

**Features**:
- Upload area placeholder
- Take Photo button (Primary)
- Choose from Gallery button (Secondary)
- Image preview after selection
- Scan button when image ready
- Retake option
- Dashed border upload area

**Navigation**: → OCR Review

---

### 15. ✅ OCR Review (`/ocr-review`)
**Route**: `/ocr-review`  
**File**: `ocr_review_screen.dart`

**Features**:
- Warning info banner
- Comparison table:
  - Measurement name
  - Scanned value
  - Editable corrected value
- Blue header row
- Inline editing
- Save measurements button
- Rescan option

**Navigation**: 
- → Home (after save)
- → OCR Scan (rescan)

---

### 16. 📜 History (`/history`)
**Route**: `/history`  
**File**: `history_screen.dart`

**Features**:
- List of past measurements
- Each card shows:
  - Date
  - Type (AI/Manual/OCR)
  - Measurement count
  - Thumbnail icon
- Empty state with icon
- Filter button (top right)
- Tap to view details

**Navigation**: → Results (view details)

---

### 17. ⚙️ Settings/Profile (`/settings`)
**Route**: `/settings`  
**File**: `settings_screen.dart`

**Features**:
- Profile photo & info
- Preferences section:
  - Measurement units
  - Language
  - Notifications
- Data & Privacy:
  - Export data
  - Privacy policy
  - Terms of service
- Account section:
  - Edit profile
  - Change password
  - Delete account (red)
- Sign out button (red outlined)
- Version number

**Navigation**: 
- → Login (sign out)
- Various settings pages

---

### 18. 📄 PDF Preview (`/pdf-preview`)
**Route**: `/pdf-preview`  
**File**: `pdf_preview_screen.dart`

**Features**:
- Professional report layout
- TailrFit branding header
- Client information card
- Measurement table
- Notes section
- Footer with branding
- Download PDF button
- Share button
- White card on gray background

**Navigation**: Back to previous screen

---

## 🎨 Design Consistency Across All Screens

### Common Elements
- **AppBar**: White background, blue icons, consistent height
- **Buttons**: Yellow primary, blue outlined secondary
- **Cards**: White with soft shadows, 16px radius
- **Spacing**: 8/12/24 grid throughout
- **Typography**: Consistent H1/H2/H3/Body hierarchy
- **Icons**: Line-based, minimalistic, 24px standard
- **Inputs**: White fill, blue focus, 12px radius
- **Loading**: Circular progress, blue/yellow colors

### Color Distribution
- **Primary Actions**: Warm Yellow (#FFD369)
- **Secondary Actions**: Primary Blue (#3559E0)
- **Backgrounds**: Light Gray (#F5F5F5)
- **Accents**: Cool Mint (#B9FFF8)
- **Success**: Green (#48BB78)
- **Warning**: Orange (#ED8936)
- **Error**: Red (#F56565)

### User Flow Summary
```
Start → Splash → Onboarding → Login/Register → OTP → Profile Setup
  ↓
Home ─┬→ Start Measurement → Reference → Capture → Process → Results
      ├→ OCR Scan → Review → Save
      ├→ Manual Entry → Save
      ├→ History → View Details
      └→ Settings → Profile/Preferences
```

---

**All screens follow the TailrFit design system with premium, modern aesthetics**
