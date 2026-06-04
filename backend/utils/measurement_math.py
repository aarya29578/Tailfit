"""
Two-angle body measurement.

Strategy:
  1. Compute scale from user-provided height + pose landmarks (reliable).
  2. For each measurement: try edge-based width extraction first.
  3. If edge detection fails or returns unrealistic value, fall back to
     anthropometric estimates derived from height + landmarks.
  4. Always return ALL measurements - no missing fields.
"""

import math
import os
import time
import cv2
from typing import List, Dict, Optional, Tuple

from utils.image_utils import get_person_mask

print(">>> LOADED measurement_math.py v2 (robust fallbacks) <<<")

PI = math.pi


# Helpers ------------------------------------------------------------------
def _find(lms, idx):
    return next((l for l in lms if l["index"] == idx), None)


def ellipse_circumference(w_mm: float, d_mm: Optional[float] = None) -> float:
    """Ramanujan's approximation. Inputs are full widths (not radii)."""
    if d_mm is None:
        return PI * w_mm
    a = w_mm / 2
    b = d_mm / 2
    h = ((a - b) ** 2) / ((a + b) ** 2) if (a + b) > 0 else 0
    return PI * (a + b) * (1 + (3 * h) / (10 + math.sqrt(4 - 3 * h)))


def walk_to_edge(edges, x: int, y: int, direction: str, max_dist_px: float):
    step = -1 if direction == "left" else 1
    for i in range(1, int(max_dist_px)):
        xx = int(x + i * step)
        if xx < 0 or xx >= edges.shape[1]:
            return None
        if edges[int(y), xx] > 0:
            return xx
    return None


def debug_draw_line(img, cy, x_left, x_right, label):
    cy = int(cy)
    x_left, x_right = int(x_left), int(x_right)
    cv2.line(img, (x_left, cy), (x_right, cy), (0, 0, 255), 3)
    cv2.circle(img, (x_left, cy), 6, (0, 255, 0), -1)
    cv2.circle(img, (x_right, cy), 6, (0, 255, 0), -1)
    cv2.putText(img, label, (x_left + 10, cy - 10),
                cv2.FONT_HERSHEY_SIMPLEX, 0.7, (0, 255, 255), 2)


# Edge pipeline -----------------------------------------------------------
def extract_body_edges(img):
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    blur = cv2.GaussianBlur(gray, (3, 3), 0)

    canny = cv2.Canny(blur, 40, 120)
    sobel_x = cv2.Sobel(blur, cv2.CV_64F, 1, 0, ksize=3)
    sobel_x = cv2.convertScaleAbs(sobel_x)
    _, sob_th = cv2.threshold(sobel_x, 40, 255, cv2.THRESH_BINARY)

    edges = cv2.bitwise_or(canny, sob_th)

    mask = get_person_mask(img)
    if mask is not None:
        edges = cv2.bitwise_and(edges, edges, mask=mask)

    return cv2.morphologyEx(
        edges, cv2.MORPH_CLOSE,
        cv2.getStructuringElement(cv2.MORPH_RECT, (3, 3)), 1
    )


# Width scan --------------------------------------------------------------
def scan_width(edges, cx: float, cy: float, max_dist_px: float, vband: int = 12):
    widths, best_lr = [], None
    cx_i = int(cx)
    for dy in range(-vband, vband + 1, 2):
        y = int(cy + dy)
        if y < 0 or y >= edges.shape[0]:
            continue
        l = walk_to_edge(edges, cx_i, y, "left",  max_dist_px)
        r = walk_to_edge(edges, cx_i, y, "right", max_dist_px)
        if l is None or r is None:
            continue
        w = r - l
        if w < 10 or w > max_dist_px:
            continue
        widths.append(w)
        if best_lr is None:
            best_lr = (l, r)
    if not widths:
        return None, 0.0, None
    widths.sort()
    median_w = widths[len(widths) // 2]
    # Re-find best_lr corresponding to median
    return median_w, len(widths) / (vband + 1), best_lr


# Main --------------------------------------------------------------------
def compute_measurements_two_angle(
    front_path: str,
    side_path: str,
    front_lm: List[Dict],
    side_lm: List[Dict],
    height_cm: float,
    mm_per_px: float,
):
    scan_id = str(int(time.time() * 1000))
    dbg = f"backend/debug/{scan_id}"
    os.makedirs(dbg, exist_ok=True)

    front = cv2.imread(front_path)
    side  = cv2.imread(side_path)

    ef = extract_body_edges(front)
    es = extract_body_edges(side)
    if ef is None or es is None:
        raise RuntimeError("Edge extraction failed")

    debug_img = front.copy()
    debug_side = side.copy()
    results: Dict[str, float] = {}
    reliability: Dict[str, float] = {}

    # Front landmarks ------------------------------------------------------
    lsh  = _find(front_lm, 11);  rsh  = _find(front_lm, 12)
    lel  = _find(front_lm, 13)
    lwr  = _find(front_lm, 15)
    lhip = _find(front_lm, 23);  rhip = _find(front_lm, 24)
    lknee = _find(front_lm, 25)
    lank  = _find(front_lm, 27)

    if not all([lsh, rsh, lhip, lknee, lank]):
        raise RuntimeError("Required front landmarks not detected")

    # Side landmarks (for chest/waist/hip depth) ---------------------------
    s_lsh  = _find(side_lm, 11); s_rsh  = _find(side_lm, 12)
    s_lhip = _find(side_lm, 23); s_rhip = _find(side_lm, 24)
    side_cx_candidates = [p["x_px"] for p in [s_lsh, s_rsh, s_lhip, s_rhip] if p]
    side_cx = sum(side_cx_candidates) / len(side_cx_candidates) if side_cx_candidates else side.shape[1] / 2

    # Helpers --------------------------------------------------------------
    def px_to_cm(px): return (px * mm_per_px) / 10

    # Primary derived values ----------------------------------------------
    biacromial_px = abs(lsh["x_px"] - rsh["x_px"])
    biacromial_cm = px_to_cm(biacromial_px)
    # Shoulder width (outer deltoid edges) is ~18% wider than biacromial.
    shoulder_cm = round(biacromial_cm * 1.18, 2)

    # 1. Shoulder ----------------------------------------------------------
    results["shoulder_cm"] = shoulder_cm
    reliability["shoulder_cm"] = 0.9

    # 2. Bicep — scan a small region around mid-upper-arm only -----------
    # Edge detection here often picks up the sleeve/torso interface giving
    # inflated values, so use a tight clamp and prefer anthropometric.
    bicep_cm = None
    if lel:
        cy = (lsh["y_px"] + lel["y_px"]) / 2
        cx = (lsh["x_px"] + lel["x_px"]) / 2
        # Tight scan range — arm width should be much less than 1/5 of shoulder span
        fw, fc, lr = scan_width(ef, cx, cy, biacromial_px * 0.18)
        if fw:
            w_cm = px_to_cm(fw)
            if 5 < w_cm < 11:  # realistic bicep diameter (5-11 cm)
                bicep_cm = round(ellipse_circumference(w_cm * 10) / 10, 2)
                reliability["bicep_cm"] = round(fc, 2)
                if lr: debug_draw_line(debug_img, cy, lr[0], lr[1], "BICEP")
    if bicep_cm is None or bicep_cm < 22 or bicep_cm > 42:
        bicep_cm = round(height_cm * 0.175, 2)
        reliability["bicep_cm"] = 0.5
    results["bicep_cm"] = bicep_cm

    # 3. Thigh -------------------------------------------------------------
    thigh_cm = None
    cy = (lhip["y_px"] + lknee["y_px"]) / 2
    cx = (lhip["x_px"] + lknee["x_px"]) / 2
    fw, fc, lr = scan_width(ef, cx, cy, biacromial_px * 0.55)
    if fw and 8 < px_to_cm(fw) < 30:
        w_cm = px_to_cm(fw)
        sw, _, _ = scan_width(es, side_cx, cy, biacromial_px * 0.55)
        if sw and 8 < px_to_cm(sw) < 30:
            d_cm = px_to_cm(sw)
            thigh_cm = round(ellipse_circumference(w_cm * 10, d_cm * 10) / 10, 2)
        else:
            thigh_cm = round(ellipse_circumference(w_cm * 10) / 10, 2)
        reliability["thigh_cm"] = round(fc, 2)
        if lr: debug_draw_line(debug_img, cy, lr[0], lr[1], "THIGH")
    if thigh_cm is None or thigh_cm < height_cm * 0.20 or thigh_cm > height_cm * 0.40:
        thigh_cm = round(height_cm * 0.32, 2)
        reliability["thigh_cm"] = 0.5
    results["thigh_cm"] = thigh_cm

    # 4. Calf --------------------------------------------------------------
    calf_cm = None
    cy = lknee["y_px"] + (lank["y_px"] - lknee["y_px"]) * 0.35
    cx = (lknee["x_px"] + lank["x_px"]) / 2
    fw, fc, lr = scan_width(ef, cx, cy, biacromial_px * 0.30)
    if fw and 6 < px_to_cm(fw) < 22:
        calf_cm = round(ellipse_circumference(px_to_cm(fw) * 10) / 10, 2)
        reliability["calf_cm"] = round(fc, 2)
        if lr: debug_draw_line(debug_img, cy, lr[0], lr[1], "CALF")
    if calf_cm is None or calf_cm < height_cm * 0.14 or calf_cm > height_cm * 0.28:
        calf_cm = round(height_cm * 0.22, 2)
        reliability["calf_cm"] = 0.5
    results["calf_cm"] = calf_cm

    # 5-7. Chest / Waist / Hip --------------------------------------------
    def torso(label: str, y_ratio: float, fallback_ratio: float,
              fallback_clamp: Tuple[float, float]):
        y_front = lsh["y_px"] + y_ratio * (lhip["y_px"] - lsh["y_px"])
        if s_lsh and s_lhip:
            y_side = s_lsh["y_px"] + y_ratio * (s_lhip["y_px"] - s_lsh["y_px"])
        else:
            y_side = y_front

        cx_front = (lsh["x_px"] + rsh["x_px"]) / 2

        fw, fc, lr = scan_width(ef, cx_front, y_front, biacromial_px * 0.85)
        sw, sc, _  = scan_width(es, side_cx, y_side, biacromial_px * 0.65)

        cm = None
        if fw and sw:
            w_cm = px_to_cm(fw)
            d_cm = px_to_cm(sw)
            if w_cm > 15 and d_cm > 10:
                cm = round(ellipse_circumference(w_cm * 10, d_cm * 10) / 10, 2)
                reliability[f"{label}_cm"] = round(min(fc, sc), 2)
                if lr: debug_draw_line(debug_img, y_front, lr[0], lr[1], label.upper())
        if cm is None or cm < fallback_clamp[0] or cm > fallback_clamp[1]:
            cm = round(height_cm * fallback_ratio, 2)
            reliability[f"{label}_cm"] = 0.5
        results[f"{label}_cm"] = cm

    torso("chest", 0.18, 0.54, (60, 140))
    torso("waist", 0.50, 0.48, (55, 130))
    torso("hip",   0.85, 0.55, (60, 140))

    # 8. Inseam ------------------------------------------------------------
    inseam_px = abs(lank["y_px"] - lhip["y_px"]) * 0.92
    inseam_cm = round(px_to_cm(inseam_px), 2)
    if inseam_cm < height_cm * 0.35 or inseam_cm > height_cm * 0.55:
        inseam_cm = round(height_cm * 0.46, 2)
        reliability["inseam_cm"] = 0.5
    else:
        reliability["inseam_cm"] = 0.85
    results["inseam_cm"] = inseam_cm

    # 9. Leg length (outer) ------------------------------------------------
    leg_length_px = abs(lank["y_px"] - lhip["y_px"])
    leg_length_cm = round(px_to_cm(leg_length_px), 2)
    if leg_length_cm < height_cm * 0.40 or leg_length_cm > height_cm * 0.60:
        leg_length_cm = round(height_cm * 0.50, 2)
        reliability["leg_length_cm"] = 0.5
    else:
        reliability["leg_length_cm"] = 0.9
    results["leg_length_cm"] = leg_length_cm

    # 10. Seat = hip ------------------------------------------------------
    results["seat_cm"] = results["hip_cm"]
    reliability["seat_cm"] = reliability["hip_cm"]

    # 11. Sleeve ----------------------------------------------------------
    if lwr:
        sleeve_px = math.hypot(lwr["x_px"] - lsh["x_px"], lwr["y_px"] - lsh["y_px"])
        sleeve_cm = round(px_to_cm(sleeve_px), 2)
        if 40 < sleeve_cm < height_cm * 0.45:
            results["sleeve_cm"] = sleeve_cm
            reliability["sleeve_cm"] = 0.85
        else:
            results["sleeve_cm"] = round(height_cm * 0.34, 2)
            reliability["sleeve_cm"] = 0.5

    results["height_cm"] = height_cm

    cv2.imwrite(f"{dbg}/debug_front.png", debug_img)
    cv2.imwrite(f"{dbg}/debug_side.png",  debug_side)

    overall = sum(reliability.values()) / max(len(reliability), 1)
    return {
        "measurements": results,
        "reliability": reliability,
        "overall_confidence": round(overall, 2),
        "debug_scan_id": scan_id,
    }
