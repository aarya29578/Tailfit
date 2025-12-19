import math
from typing import List, Dict, Optional, Tuple
import cv2
import numpy as np


# ===============================
# Landmark indices (MediaPipe)
# ===============================
LANDMARK_INDEX_ANKLES = (27, 28)
LANDMARK_INDEX_NOSE = 0
LANDMARK_INDEX_LEFT_SHOULDER = 11
LANDMARK_INDEX_RIGHT_SHOULDER = 12
LANDMARK_INDEX_LEFT_HIP = 23
LANDMARK_INDEX_RIGHT_HIP = 24


# ===============================
# A4 constants
# ===============================
A4_WIDTH_CM = 21.0
A4_HEIGHT_CM = 29.7
A4_ASPECT = A4_HEIGHT_CM / A4_WIDTH_CM  # ≈ 1.414


# ===============================
# Utility helpers
# ===============================
def _mean_visibility(landmarks: List[Dict]) -> float:
    if not landmarks:
        return 0.0
    vis = [lm.get("visibility", 0.0) for lm in landmarks if "visibility" in lm]
    return float(sum(vis) / len(vis)) if vis else 0.0


def _find_landmark(landmarks: List[Dict], idx: int):
    for lm in landmarks:
        if lm.get("index") == idx:
            return lm
    return None


def _pixel_distance(a: tuple, b: tuple) -> float:
    return math.hypot(a[0] - b[0], a[1] - b[1])


# ===============================
# Pose-based pixel measurements
# ===============================
def pixel_height_from_landmarks(landmarks: List[Dict]) -> Optional[float]:
    if not landmarks:
        return None

    nose = _find_landmark(landmarks, LANDMARK_INDEX_NOSE)
    lank = _find_landmark(landmarks, LANDMARK_INDEX_ANKLES[0])
    rank = _find_landmark(landmarks, LANDMARK_INDEX_ANKLES[1])

    if nose is None:
        return None

    if lank and rank:
        ank_x = (lank["x_px"] + rank["x_px"]) / 2.0
        ank_y = (lank["y_px"] + rank["y_px"]) / 2.0
        ankle_pt = (ank_x, ank_y)
    elif lank:
        ankle_pt = (lank["x_px"], lank["y_px"])
    elif rank:
        ankle_pt = (rank["x_px"], rank["y_px"])
    else:
        return None

    nose_pt = (nose["x_px"], nose["y_px"])
    return _pixel_distance(nose_pt, ankle_pt)


def shoulder_width_px(landmarks: List[Dict]) -> Optional[float]:
    l = _find_landmark(landmarks, LANDMARK_INDEX_LEFT_SHOULDER)
    r = _find_landmark(landmarks, LANDMARK_INDEX_RIGHT_SHOULDER)
    if l and r:
        return _pixel_distance((l["x_px"], l["y_px"]), (r["x_px"], r["y_px"]))
    return None


# ===============================
# Relaxed A4 detector (WITH DEBUG IMAGE)
# ===============================
def detect_a4_relaxed(
    image_bgr: np.ndarray,
    foot_y_px: float
) -> Tuple[Optional[float], float]:

    gray = cv2.cvtColor(image_bgr, cv2.COLOR_BGR2GRAY)
    blur = cv2.GaussianBlur(gray, (5, 5), 0)
    edges = cv2.Canny(blur, 60, 160)
    edges = cv2.dilate(edges, None)

    contours, _ = cv2.findContours(
        edges, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE
    )

    h, w = image_bgr.shape[:2]
    img_area = h * w

    best_scale = None
    best_conf = 0.0
    best_rect = None

    for cnt in contours:
        area = cv2.contourArea(cnt)
        if area < img_area * 0.002 or area > img_area * 0.25:
            continue

        rect = cv2.minAreaRect(cnt)
        (cx, cy), (rw, rh), _ = rect

        if rw <= 1 or rh <= 1:
            continue

        long, short = max(rw, rh), min(rw, rh)
        aspect = long / short
        aspect_err = abs(aspect - A4_ASPECT) / A4_ASPECT

        # allow ±20% error
        if aspect_err > 0.2:
            continue

        # must be near feet
        if cy < foot_y_px - 120:
            continue

        px_height = long
        mm_per_px = (A4_HEIGHT_CM * 10.0) / px_height

        conf = (1.0 - aspect_err)
        conf *= min(1.0, area / (img_area * 0.01))

        if conf > best_conf:
            best_conf = conf
            best_scale = mm_per_px
            best_rect = rect

    # ===============================
    # SAVE DEBUG IMAGE (ALWAYS)
    # ===============================
    debug_img = image_bgr.copy()

    if best_rect is not None:
        box = cv2.boxPoints(best_rect)
        box = box.astype(int)
        cv2.drawContours(debug_img, [box], 0, (0, 255, 0), 3)
        cv2.putText(
            debug_img,
            f"A4 detected (conf {best_conf:.2f})",
            (10, 30),
            cv2.FONT_HERSHEY_SIMPLEX,
            0.9,
            (0, 255, 0),
            2
        )
    else:
        cv2.putText(
            debug_img,
            "A4 NOT detected",
            (10, 30),
            cv2.FONT_HERSHEY_SIMPLEX,
            0.9,
            (0, 0, 255),
            2
        )

    cv2.imwrite("debug_a4_detect.png", debug_img)

    if best_scale is None:
        return None, 0.0

    return best_scale, min(1.0, best_conf)


# ===============================
# Scale fusion
# ===============================
def fuse_scales(
    scale_a4: Optional[float],
    conf_a4: float,
    scale_h: Optional[float],
    conf_h: float
) -> Tuple[Optional[float], float]:

    if scale_a4 is None and scale_h is None:
        return None, 0.0

    if scale_a4 is None:
        return scale_h, conf_h

    if scale_h is None:
        return scale_a4, conf_a4

    total = conf_a4 + conf_h
    fused = (scale_a4 * conf_a4 + scale_h * conf_h) / total
    confidence = min(1.0, total / 2.0)

    return fused, confidence


# ===============================
# MAIN SCALE ESTIMATOR
# ===============================
def estimate_scale_from_landmarks(
    front_landmarks: Optional[List[Dict]],
    side_landmarks: Optional[List[Dict]],
    back_landmarks: Optional[List[Dict]],
    height_cm: float,
    front_image: Optional[np.ndarray] = None,
) -> Optional[Tuple[float, float]]:

    candidates = []

    if front_landmarks:
        ph_front = pixel_height_from_landmarks(front_landmarks)
        if ph_front and ph_front > 1:
            candidates.append(("front", ph_front, _mean_visibility(front_landmarks)))

    if side_landmarks:
        ph_side = pixel_height_from_landmarks(side_landmarks)
        if ph_side and ph_side > 1:
            candidates.append(("side", ph_side, _mean_visibility(side_landmarks)))

    if not candidates:
        return None

    weighted_px = sum(px for _, px, _ in candidates) / len(candidates)
    scale_h = (height_cm * 10.0) / weighted_px

    conf_h = sum(vis for _, _, vis in candidates) / len(candidates)

    scale_a4 = None
    conf_a4 = 0.0

    if front_image is not None and front_landmarks:
        lank = _find_landmark(front_landmarks, LANDMARK_INDEX_ANKLES[0])
        rank = _find_landmark(front_landmarks, LANDMARK_INDEX_ANKLES[1])
        foot_y = max(
            (lank["y_px"] if lank else 0),
            (rank["y_px"] if rank else 0),
        )
        scale_a4, conf_a4 = detect_a4_relaxed(front_image, foot_y)

    return fuse_scales(scale_a4, conf_a4, scale_h, conf_h)
