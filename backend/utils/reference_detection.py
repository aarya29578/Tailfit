import cv2
import numpy as np
from paddleocr import PaddleOCR
from typing import Optional

# PaddleOCR AI detector
ocr = PaddleOCR(lang='en')

# Real world object sizes (mm)
REFERENCE_SIZES = {
    "card": (85.60, 53.98),
    "a4": (210.0, 297.0),
    "marker": (85.60, 53.98),
}

# ---------------------------------------------------------
# Detect reference + compute mm-per-pixel scale
# ---------------------------------------------------------
def detect_reference_and_compute_scale(image_path: str, referenceType: str = "card"):

    referenceType = referenceType.lower().strip()
    if referenceType not in REFERENCE_SIZES:
        referenceType = "card"

    # Try AI detection (SAFE)
    corners, w, h = detect_rectangle_ai(image_path)

    # Fallback to OpenCV
    if corners is None:
        corners = detect_rectangle_opencv(image_path)
        if corners is None:
            return None
        w, h = compute_pixel_dimensions(corners)

    real_w, real_h = REFERENCE_SIZES[referenceType]

    # mm-per-pixel
    scale_w = real_w / w
    scale_h = real_h / h
    scale = (scale_w + scale_h) / 2

    return {
        "pixel_width": float(w),
        "pixel_height": float(h),
        "real_width_mm": real_w,
        "real_height_mm": real_h,
        "scale_mm_per_pixel": float(scale),
        "corners": corners.tolist(),
        "confidence": 0.90,
    }


# ---------------------------------------------------------
# SAFE AI Detector (PaddleOCR)
# ---------------------------------------------------------
def detect_rectangle_ai(image_path):
    try:
        output = ocr.ocr(image_path, cls=True)
    except Exception:
        return None, 0, 0

    # Safety: If OCR returned None or empty
    if output is None or len(output) == 0:
        return None, 0, 0

    candidates = []

    for block in output:
        if block is None:
            continue

        for item in block:
            try:
                box, _, _ = item
            except Exception:
                continue

            if box is None:
                continue

            box = np.array(box).astype(np.float32)
            area = cv2.contourArea(box)

            if area > 2000:  # filter noise
                candidates.append((area, box))

    # No rectangles found
    if not candidates:
        return None, 0, 0

    # Pick largest detected box
    candidates.sort(reverse=True, key=lambda x: x[0])
    _, best_box = candidates[0]

    best_box = order_points(best_box)
    w, h = compute_pixel_dimensions(best_box)

    return best_box, w, h


# ---------------------------------------------------------
# OpenCV rectangle detection (fallback)
# ---------------------------------------------------------
def detect_rectangle_opencv(image_path) -> Optional[np.ndarray]:
    img = cv2.imread(image_path)
    if img is None:
        return None

    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    blur = cv2.GaussianBlur(gray, (7, 7), 0)

    edges = cv2.Canny(blur, 40, 120)

    kernel = cv2.getStructuringElement(cv2.MORPH_RECT, (5, 5))
    edges = cv2.morphologyEx(edges, cv2.MORPH_CLOSE, kernel)

    contours, _ = cv2.findContours(edges, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    if not contours:
        return None

    contours = sorted(contours, key=cv2.contourArea, reverse=True)

    for cnt in contours[:5]:
        peri = cv2.arcLength(cnt, True)
        approx = cv2.approxPolyDP(cnt, 0.03 * peri, True)
        pts = approx.reshape(-1, 2)

        if len(pts) < 4:
            continue

        if len(pts) > 4:
            pts = select_best_4_points(pts)

        rect = order_points(pts.astype(np.float32))
        area = cv2.contourArea(rect)

        if area > 8000:
            return rect

    return None


def select_best_4_points(pts):
    pts = np.array(pts)
    s = pts.sum(axis=1)
    diff = np.diff(pts, axis=1)
    tl = pts[np.argmin(s)]
    br = pts[np.argmax(s)]
    tr = pts[np.argmax(diff)]
    bl = pts[np.argmin(diff)]
    return np.array([tl, tr, br, bl])


def compute_pixel_dimensions(corners):
    tl, tr, br, bl = corners
    pixel_w = (np.linalg.norm(tr - tl) + np.linalg.norm(br - bl)) / 2
    pixel_h = (np.linalg.norm(bl - tl) + np.linalg.norm(br - tr)) / 2
    return pixel_w, pixel_h


def order_points(pts):
    rect = np.zeros((4, 2), dtype="float32")
    s = pts.sum(axis=1)
    diff = np.diff(pts, axis=1)
    rect[0] = pts[np.argmin(s)]
    rect[2] = pts[np.argmax(s)]
    rect[1] = pts[np.argmin(diff)]
    rect[3] = pts[np.argmax(diff)]
    return rect
