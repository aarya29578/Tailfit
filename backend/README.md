TailFit AI Backend
===================

This FastAPI service implements reference detection, homography-based scaling, MediaPipe pose detection, measurement extraction, PDF generation and OCR endpoint for handwritten notes.

Setup (Python 3.11+ recommended):

1. Create and activate a virtual environment

```bash
python -m venv .venv
source .venv/bin/activate  # or .venv\Scripts\activate on Windows
pip install -r requirements.txt
```

2. Run the server (development):

```bash
uvicorn backend.main:app --host 0.0.0.0 --port 8000 --reload
```

Notes:
- Ensure Tesseract is installed on the host for OCR (`tesseract` CLI available).
- MediaPipe requires proper platform support; CPU mode is used here.
