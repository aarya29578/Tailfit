# TailrFit Backend Setup Guide

## Overview
This document provides instructions for setting up the FastAPI backend for TailrFit body measurement system.

## Backend Tech Stack
- **Python 3.11+**
- **FastAPI** - Web framework
- **OpenCV** - Image processing
- **MediaPipe** - Pose detection
- **Tesseract/PaddleOCR** - OCR for handwritten notes
- **Firebase Admin SDK** - Authentication and storage

## Prerequisites
```bash
# Install Python 3.11+
python --version

# Install pip
pip --version
```

## Backend Setup

### 1. Create Backend Directory
```bash
mkdir tailrfit_backend
cd tailrfit_backend
```

### 2. Create Virtual Environment
```bash
python -m venv venv

# Activate (Windows)
venv\Scripts\activate

# Activate (Linux/Mac)
source venv/bin/activate
```

### 3. Install Dependencies
Create `requirements.txt`:
```txt
fastapi==0.104.1
uvicorn[standard]==0.24.0
python-multipart==0.0.6
opencv-python==4.8.1.78
mediapipe==0.10.8
numpy==1.26.2
pillow==10.1.0
firebase-admin==6.3.0
pytesseract==0.3.10
paddleocr==2.7.0.3
python-dotenv==1.0.0
pydantic==2.5.0
```

Install:
```bash
pip install -r requirements.txt
```

### 4. Install Tesseract OCR
**Windows:**
- Download from: https://github.com/UB-Mannheim/tesseract/wiki
- Add to PATH

**Linux:**
```bash
sudo apt-get install tesseract-ocr
```

**Mac:**
```bash
brew install tesseract
```

### 5. Create Main API File (`main.py`)
```python
from fastapi import FastAPI, File, UploadFile, Form
from fastapi.middleware.cors import CORSMiddleware
import cv2
import mediapipe as mp
import numpy as np
from PIL import Image
import io
import json

app = FastAPI(title="TailrFit AI API")

# CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Initialize MediaPipe
mp_pose = mp.solutions.pose
mp_objectron = mp.solutions.objectron

# Reference object dimensions (cm)
REFERENCE_DIMENSIONS = {
    "credit_card": {"width": 8.56, "height": 5.398},
    "a4_paper": {"width": 21.0, "height": 29.7},
    "marker_card": {"width": 10.0, "height": 10.0}
}

@app.get("/")
def read_root():
    return {"message": "TailrFit AI API is running"}

@app.get("/health")
def health_check():
    return {"status": "healthy", "version": "1.0.0"}

@app.post("/api/measure")
async def measure_body(
    image: UploadFile = File(...),
    reference_object: str = Form(...),
    gender: str = Form(...)
):
    """Process body measurement from image"""
    try:
        # Read image
        contents = await image.read()
        nparr = np.frombuffer(contents, np.uint8)
        img = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
        
        # Detect reference object and get scale
        scale = detect_reference_object(img, reference_object)
        
        # Detect pose and calculate measurements
        measurements = calculate_body_measurements(img, scale, gender)
        
        return {
            "success": True,
            "measurements": measurements,
            "scale": scale
        }
    except Exception as e:
        return {"success": False, "error": str(e)}

def detect_reference_object(img, ref_type):
    """Detect reference object and calculate pixel-to-cm scale"""
    # Placeholder - implement actual detection
    # Use computer vision to detect the reference object
    # Return pixels per centimeter ratio
    return 10.0  # Example: 10 pixels = 1 cm

def calculate_body_measurements(img, scale, gender):
    """Calculate body measurements using MediaPipe pose detection"""
    with mp_pose.Pose(
        static_image_mode=True,
        model_complexity=2,
        min_detection_confidence=0.5
    ) as pose:
        # Convert to RGB
        img_rgb = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)
        results = pose.process(img_rgb)
        
        if not results.pose_landmarks:
            raise Exception("No person detected in image")
        
        # Extract measurements based on landmarks
        measurements = extract_measurements(results.pose_landmarks, scale, gender)
        
        return measurements

def extract_measurements(landmarks, scale, gender):
    """Extract body measurements from pose landmarks"""
    # Placeholder measurements with confidence scores
    # Implement actual measurement extraction based on landmarks
    
    if gender.lower() == "male":
        return {
            "shoulder_width": {"value": 45.5, "unit": "cm", "confidence": 0.92},
            "chest": {"value": 102.0, "unit": "cm", "confidence": 0.88},
            "waist": {"value": 85.0, "unit": "cm", "confidence": 0.90},
            "hips": {"value": 98.0, "unit": "cm", "confidence": 0.87},
            "neck": {"value": 38.0, "unit": "cm", "confidence": 0.85},
            "sleeve_length": {"value": 62.0, "unit": "cm", "confidence": 0.83},
            "shirt_length": {"value": 75.0, "unit": "cm", "confidence": 0.86},
            "inseam": {"value": 81.0, "unit": "cm", "confidence": 0.84}
        }
    else:
        return {
            "shoulder_width": {"value": 38.0, "unit": "cm", "confidence": 0.91},
            "bust": {"value": 92.0, "unit": "cm", "confidence": 0.89},
            "under_bust": {"value": 78.0, "unit": "cm", "confidence": 0.87},
            "waist": {"value": 70.0, "unit": "cm", "confidence": 0.90},
            "hips": {"value": 95.0, "unit": "cm", "confidence": 0.88},
            "sleeve_length": {"value": 58.0, "unit": "cm", "confidence": 0.84},
            "dress_length": {"value": 95.0, "unit": "cm", "confidence": 0.85},
            "inseam": {"value": 75.0, "unit": "cm", "confidence": 0.83}
        }

@app.post("/api/validate-image")
async def validate_image(image: UploadFile = File(...)):
    """Validate image quality"""
    try:
        contents = await image.read()
        nparr = np.frombuffer(contents, np.uint8)
        img = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
        
        # Check lighting, blur, alignment
        is_valid, warnings = validate_image_quality(img)
        
        return {
            "is_valid": is_valid,
            "warnings": warnings,
            "lighting": "good",
            "alignment": "centered",
            "blur_score": 0.9
        }
    except Exception as e:
        return {"is_valid": False, "error": str(e)}

def validate_image_quality(img):
    """Validate image quality metrics"""
    warnings = []
    
    # Check brightness
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    brightness = np.mean(gray)
    if brightness < 50:
        warnings.append("Image is too dark")
    elif brightness > 200:
        warnings.append("Image is too bright")
    
    # Check blur
    laplacian_var = cv2.Laplacian(gray, cv2.CV_64F).var()
    if laplacian_var < 100:
        warnings.append("Image is blurry")
    
    is_valid = len(warnings) == 0
    return is_valid, warnings

@app.post("/api/ocr/parse-measurements")
async def parse_ocr_measurements(
    image: UploadFile = File(...),
    gender: str = Form(...)
):
    """Extract measurements from handwritten notes using OCR"""
    try:
        import pytesseract
        
        contents = await image.read()
        img = Image.open(io.BytesIO(contents))
        
        # Perform OCR
        text = pytesseract.image_to_string(img)
        
        # Parse measurements from text
        measurements = parse_measurements_from_text(text, gender)
        
        return {
            "success": True,
            "raw_text": text,
            "measurements": measurements
        }
    except Exception as e:
        return {"success": False, "error": str(e)}

def parse_measurements_from_text(text, gender):
    """Parse measurement values from OCR text"""
    import re
    
    measurements = {}
    
    # Define patterns for common measurements
    patterns = {
        "shoulder_width": r"shoulder[:\s]*(\d+\.?\d*)",
        "chest": r"chest[:\s]*(\d+\.?\d*)",
        "bust": r"bust[:\s]*(\d+\.?\d*)",
        "waist": r"waist[:\s]*(\d+\.?\d*)",
        "hips": r"hips?[:\s]*(\d+\.?\d*)"
    }
    
    for key, pattern in patterns.items():
        match = re.search(pattern, text, re.IGNORECASE)
        if match:
            measurements[key] = {
                "value": float(match.group(1)),
                "unit": "cm",
                "confidence": 0.8
            }
    
    return measurements

@app.post("/api/compare-measurements")
async def compare_measurements(data: dict):
    """Compare AI vs Manual measurements"""
    ai_measurements = data.get("ai_measurements", {})
    manual_measurements = data.get("manual_measurements", {})
    
    comparison = {}
    for key in ai_measurements.keys():
        if key in manual_measurements:
            ai_val = ai_measurements[key]["value"]
            manual_val = manual_measurements[key]["value"]
            diff = abs(ai_val - manual_val)
            
            comparison[key] = {
                "ai_value": ai_val,
                "manual_value": manual_val,
                "difference": diff,
                "within_tolerance": diff <= 2.0,
                "percentage_diff": (diff / manual_val) * 100
            }
    
    return {"comparison": comparison}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
```

### 6. Run the Backend
```bash
# Development
uvicorn main:app --reload --host 0.0.0.0 --port 8000

# Production
uvicorn main:app --host 0.0.0.0 --port 8000 --workers 4
```

### 7. Test API
```bash
curl http://localhost:8000/health
```

## Deployment Options

### Option 1: Render
1. Create account at render.com
2. Connect GitHub repository
3. Create new Web Service
4. Set build command: `pip install -r requirements.txt`
5. Set start command: `uvicorn main:app --host 0.0.0.0 --port $PORT`

### Option 2: DigitalOcean
1. Create Droplet (Ubuntu 22.04)
2. SSH into droplet
3. Clone repository
4. Install dependencies
5. Setup systemd service
6. Configure Nginx reverse proxy

### Option 3: Firebase Hosting + Cloud Functions
Use Firebase Cloud Functions for serverless deployment

## Update Flutter App
Update `lib/services/api_service.dart`:
```dart
static const String baseUrl = 'https://your-backend-url.com/api';
```

## Firebase Setup

### 1. Create Firebase Project
- Go to console.firebase.google.com
- Create new project
- Enable Authentication (Email/Password)
- Enable Firestore Database
- Enable Storage

### 2. Download Config Files
- Android: `google-services.json` → `android/app/`
- iOS: `GoogleService-Info.plist` → `ios/Runner/`

### 3. Update Flutter App
Already configured in pubspec.yaml

## Environment Variables
Create `.env` file:
```
FIREBASE_API_KEY=your_api_key
FIREBASE_PROJECT_ID=your_project_id
API_URL=http://localhost:8000/api
```

## Testing
```bash
# Test measurement endpoint
curl -X POST http://localhost:8000/api/measure \
  -F "image=@test_image.jpg" \
  -F "reference_object=credit_card" \
  -F "gender=male"
```

## Notes
- The backend includes placeholder implementations
- Actual ML models need to be trained and integrated
- Image processing algorithms need refinement
- Security measures should be added for production
- Rate limiting and authentication should be implemented
