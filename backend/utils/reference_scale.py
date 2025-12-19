# backend/utils/reference_scale.py

from typing import Optional, Tuple, Dict
import cv2
import numpy as np

# -----------------------------
# A4 constants
# -----------------------------
A4_LONG_MM = 297.0
A4_SHORT_MM = 210.0
A4_ASPECT = A4_LONG_MM / A4_SHORT_MM  # ≈ 1.414

# -----------------------------
# Detection tuning (for REAL photos)
# -----------------------------
ASPECT_TOL = 0.40            # very forgiving (±40%)
MIN_AREA_RATIO = 0.001       # allow small visible area
FLOOR_REGION_START = 0.60    # bottom 40% of image

CANNY_1 = 40
CANNY_2 = 120


def detect_reference_scale(image_path: str) -> Optional[Tuple[float, str, Dict]]:
    """
    Robust A4 paper detector.
    Allows:
      - feet on paper
      - partial occlusion
      - perspective distortion
      - skewed rectangles

    Returns:
      (mm_per_px, "a4_paper", debug_info)
      OR None if not confident
    """

    img = cv2.imread(image_path)
    if img is None:
        return None

    h, w = img.shape[:2]
    img_area = h * w
    min_area_px = img_area * MIN_AREA_RATIO

    debug_fail = {"detected": False}

    # -----------------------------
    # Preprocess
    # -----------------------------
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    gray = cv2.GaussianBlur(gray, (5, 5), 0)

    edges = cv2.Canny(gray, CANNY_1, CANNY_2)
    kernel = cv2.getStructuringElement(cv2.MORPH_RECT, (5, 5))
    edges = cv2.morphologyEx(edges, cv2.MORPH_CLOSE, kernel, iterations=2)

    contours, _ = cv2.findContours(
        edges, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE
    )

    if not contours:
        debug_fail["reason"] = "no_contours"
        return None

    # -----------------------------
    # Find BEST candidate
    # -----------------------------
    best_score = 0.0
    best_result = None

    for cnt in contours:
        area = cv2.contourArea(cnt)
        if area < min_area_px:
            continue

        rect = cv2.minAreaRect(cnt)
        (cx, cy), (rw, rh), angle = rect

        # Floor-plane assumption
        if cy < h * FLOOR_REGION_START:
            continue

        long_px = max(rw, rh)
        short_px = min(rw, rh)

        if short_px < 10:
            continue

        aspect = long_px / short_px
        if abs(aspect - A4_ASPECT) > A4_ASPECT * ASPECT_TOL:
            continue

        mm_per_px = A4_LONG_MM / long_px

        # realistic mobile camera limits
        if not (0.2 <= mm_per_px <= 1.2):
            continue

        # -----------------------------
        # Scoring (favor large + correct)
        # -----------------------------
        aspect_score = 1.0 - abs(aspect - A4_ASPECT) / A4_ASPECT
        area_score = min(1.0, area / (img_area * 0.02))
        score = aspect_score * 0.6 + area_score * 0.4

        if score > best_score:
            best_score = score
            best_result = {
                "mm_per_px": mm_per_px,
                "debug": {
                    "detected": True,
                    "area_px": int(area),
                    "center_y": int(cy),
                    "aspect_ratio": round(aspect, 3),
                    "angle": round(angle, 2),
                    "mm_per_px": round(mm_per_px, 4),
                    "confidence_score": round(score, 3),
                    "note": "partial occlusion + feet allowed",
                }
            }

    if best_result is None:
        debug_fail["reason"] = "no_valid_a4_candidate"
        return None

    return (
        float(best_result["mm_per_px"]),
        "a4_paper",
        best_result["debug"]
    )
