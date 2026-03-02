import math
from typing import List, Dict, Optional, Tuple
import cv2
import numpy as np


# ===============================
# Landmark indices (MediaPipe)
# ===============================
LANDMARK_INDEX_ANKLES = (27, 28)
LANDMARK_INDEX_NOSE = 0


# ===============================
# A4 constants
# ===============================
A4_WIDTH_CM = 21.0
A4_HEIGHT_CM = 29.7
A4_ASPECT = A4_HEIGHT_CM / A4_WIDTH_CM


# ===============================
# Helpers
# ===============================
def _find_landmark(landmarks: List[Dict], idx: int):
    for lm in landmarks:
        if lm.get("index") == idx:
            return lm
    return None


def _pixel_distance(a: tuple, b: tuple) -> float:
    return math.hypot(a[0] - b[0], a[1] - b[1])


# ===============================
# Pixel height from pose
# ===============================
def pixel_height_from_landmarks(landmarks: List[Dict]) -> Optional[float]:
    nose = _find_landmark(landmarks, LANDMARK_INDEX_NOSE)
    la = _find_landmark(landmarks, LANDMARK_INDEX_ANKLES[0])
    ra = _find_landmark(landmarks, LANDMARK_INDEX_ANKLES[1])

    if nose is None:
        return None

    if la and ra:
        ankle = ((la["x_px"] + ra["x_px"]) / 2, (la["y_px"] + ra["y_px"]) / 2)
    elif la:
        ankle = (la["x_px"], la["y_px"])
    elif ra:
        ankle = (ra["x_px"], ra["y_px"])
    else:
        return None

    return _pixel_distance((nose["x_px"], nose["y_px"]), ankle)


# ===============================
# Relaxed A4 detection (optional)
# ===============================
def detect_a4_relaxed(image_bgr: np.ndarray, foot_y_px: float):
    gray = cv2.cvtColor(image_bgr, cv2.COLOR_BGR2GRAY)
    blur = cv2.GaussianBlur(gray, (5, 5), 0)
    edges = cv2.Canny(blur, 60, 160)
    edges = cv2.dilate(edges, None)

    contours, _ = cv2.findContours(edges, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)

    h, w = image_bgr.shape[:2]
    img_area = h * w

    best_scale = None
    best_conf = 0.0

    for cnt in contours:
        area = cv2.contourArea(cnt)
        if area < img_area * 0.002 or area > img_area * 0.25:
            continue

        rect = cv2.minAreaRect(cnt)
        (_, cy), (rw, rh), _ = rect

        long, short = max(rw, rh), min(rw, rh)
        if short < 5:
            continue

        aspect = long / short
        aspect_err = abs(aspect - A4_ASPECT) / A4_ASPECT
        if aspect_err > 0.25:
            continue

        if cy < foot_y_px - 200:
            continue

        px_height = long
        mm_per_px = (A4_HEIGHT_CM * 10.0) / px_height

        conf = (1.0 - aspect_err) * min(1.0, area / (img_area * 0.01))

        if conf > best_conf:
            best_conf = conf
            best_scale = mm_per_px

    return best_scale, best_conf


# ===============================
# MAIN SCALE ESTIMATOR (SAFE)
# ===============================
def estimate_scale_from_landmarks(
    front_landmarks: Optional[List[Dict]],
    side_landmarks: Optional[List[Dict]],
    back_landmarks: Optional[List[Dict]],
    height_cm: float,
    front_image: Optional[np.ndarray] = None,
) -> Optional[Tuple[float, float]]:

    # ---------------------------
    # HEIGHT-BASED SCALE (BASE)
    # ---------------------------
    px_heights = []

    for lms in (front_landmarks, side_landmarks):
        if lms:
            ph = pixel_height_from_landmarks(lms)
            if ph and ph > 1:
                px_heights.append(ph)

    if not px_heights:
        return None  # pose failed

    mean_px_height = sum(px_heights) / len(px_heights)
    scale_h = (height_cm * 10.0) / mean_px_height
    conf_h = 0.6  # baseline confidence

    # ---------------------------
    # OPTIONAL A4 BOOST
    # ---------------------------
    scale_a4 = None
    conf_a4 = 0.0

    if front_image is not None and front_landmarks:
        la = _find_landmark(front_landmarks, LANDMARK_INDEX_ANKLES[0])
        ra = _find_landmark(front_landmarks, LANDMARK_INDEX_ANKLES[1])
        foot_y = max(
            (la["y_px"] if la else 0),
            (ra["y_px"] if ra else 0),
        )
        scale_a4, conf_a4 = detect_a4_relaxed(front_image, foot_y)

    # ---------------------------
    # FUSION (NEVER FAILS)
    # ---------------------------
    if scale_a4 and conf_a4 > 0.3:
        fused_scale = (scale_h * conf_h + scale_a4 * conf_a4) / (conf_h + conf_a4)
        fused_conf = min(1.0, conf_h + conf_a4)
    else:
        fused_scale = scale_h
        fused_conf = conf_h

    return fused_scale, fused_conf
