import math
import os
import time
import cv2
from typing import List, Dict

from utils.image_utils import get_person_mask

print(">>> LOADED FULL measurement_math.py (FINAL FIXED) <<<")

PI = math.pi


# ----------------- HELPERS -----------------

def _find(lms, idx):
    return next(l for l in lms if l["index"] == idx)


def ellipse_circumference(w_mm, d_mm=None):
    if d_mm is None:
        return PI * w_mm
    return PI * math.sqrt(2 * (w_mm * w_mm + d_mm * d_mm))


def walk_to_edge(edges, x, y, direction, max_dist_px):
    step = -1 if direction == "left" else 1
    for i in range(1, int(max_dist_px)):
        xx = int(x + i * step)
        if xx < 0 or xx >= edges.shape[1]:
            break
        if edges[int(y), xx] > 0:
            return xx
    return None


# ----------------- DEBUG DRAW -----------------

def debug_draw_line(img, cy, x_left, x_right, label):
    cy = int(cy)
    x_left, x_right = int(x_left), int(x_right)

    cv2.line(img, (x_left, cy), (x_right, cy), (0, 0, 255), 3)
    cv2.circle(img, (x_left, cy), 6, (0, 255, 0), -1)
    cv2.circle(img, (x_right, cy), 6, (0, 255, 0), -1)

    cv2.putText(
        img, label, (x_left + 10, cy - 10),
        cv2.FONT_HERSHEY_SIMPLEX, 0.7, (0, 255, 255), 2
    )


# ----------------- EDGE PIPELINE -----------------

def extract_body_edges(img):
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    edges = cv2.Canny(cv2.GaussianBlur(gray, (3, 3), 0), 60, 140)

    mask = get_person_mask(img)
    if mask is None:
        return None

    edges = cv2.bitwise_and(edges, edges, mask=mask)
    return cv2.morphologyEx(
        edges, cv2.MORPH_CLOSE,
        cv2.getStructuringElement(cv2.MORPH_RECT, (3, 3)), 1
    )


# ----------------- WIDTH SCAN -----------------

def scan_width(edges, cx, cy, max_dist_px, vband=8):
    widths, best_lr = [], None

    for dy in range(-vband, vband + 1, 2):
        y = int(cy + dy)
        if y < 0 or y >= edges.shape[0]:
            continue

        l = walk_to_edge(edges, cx, y, "left", max_dist_px)
        r = walk_to_edge(edges, cx, y, "right", max_dist_px)

        if l is None or r is None:
            continue

        w = r - l
        if w < 15 or w > max_dist_px:
            continue

        widths.append(w)
        best_lr = (l, r)

    if not widths:
        return None, 0.0, None

    widths.sort()
    return widths[len(widths)//2], len(widths)/(vband+1), best_lr


# ----------------- MAIN -----------------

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
    side = cv2.imread(side_path)

    ef = extract_body_edges(front)
    es = extract_body_edges(side)
    if ef is None or es is None:
        raise RuntimeError("Edge extraction failed")

    debug_img = front.copy()
    results, reliability = {}, {}

    # LANDMARKS
    lsh, rsh = _find(front_lm, 11), _find(front_lm, 12)
    lel, rel = _find(front_lm, 13), _find(front_lm, 14)
    lhip, lknee, lank = _find(front_lm, 23), _find(front_lm, 25), _find(front_lm, 27)

    shoulder_px = abs(lsh["x_px"] - rsh["x_px"])
    shoulder_cm = (shoulder_px * mm_per_px) / 10

    # ---------------- BICEP (LEFT ARM) ----------------
    cy = (lsh["y_px"] + lel["y_px"]) / 2
    cx = lsh["x_px"]
    fw, fc, lr = scan_width(ef, cx, cy, shoulder_px * 0.3)
    if fw:
        cm = ellipse_circumference(fw * mm_per_px) / 10
        results["bicep_cm"] = round(min(cm, height_cm * 0.18), 2)
        reliability["bicep_cm"] = round(fc, 2)
        debug_draw_line(debug_img, cy, lr[0], lr[1], "BICEP")

    # ---------------- THIGH (LEFT LEG) ----------------
    cy = (lhip["y_px"] + lknee["y_px"]) / 2
    cx = lhip["x_px"]
    fw, fc, lr = scan_width(ef, cx, cy, shoulder_px * 0.6)
    if fw:
        cm = ellipse_circumference(fw * mm_per_px) / 10
        results["thigh_cm"] = round(min(cm, height_cm * 0.35), 2)
        reliability["thigh_cm"] = round(fc, 2)
        debug_draw_line(debug_img, cy, lr[0], lr[1], "THIGH")

    # ---------------- CALF (LEFT LEG) ----------------
    cy = (lknee["y_px"] + lank["y_px"]) / 2
    cx = lknee["x_px"]
    fw, fc, lr = scan_width(ef, cx, cy, shoulder_px * 0.4)
    if fw:
        cm = ellipse_circumference(fw * mm_per_px) / 10
        results["calf_cm"] = round(min(cm, height_cm * 0.25), 2)
        reliability["calf_cm"] = round(fc, 2)
        debug_draw_line(debug_img, cy, lr[0], lr[1], "CALF")

    # ---------------- TORSO ----------------
    def torso(label, ratio, clamp):
        y = lsh["y_px"] + ratio * (lhip["y_px"] - lsh["y_px"])
        cx = (lsh["x_px"] + rsh["x_px"]) / 2

        fw, fc, lr = scan_width(ef, cx, y, shoulder_px * 0.7)
        sw, sc, _ = scan_width(es, cx, y, shoulder_px * 0.6)

        if fw and sw:
            cm = ellipse_circumference(fw * mm_per_px, sw * mm_per_px) / 10
            cm = min(cm, shoulder_cm * clamp)
            results[f"{label}_cm"] = round(cm, 2)
            reliability[f"{label}_cm"] = round(min(fc, sc), 2)
            debug_draw_line(debug_img, y, lr[0], lr[1], label.upper())

    torso("chest", 0.15, 2.3)
    torso("waist", 0.5, 2.0)
    torso("hip", 0.9, 2.4)

    results["shoulder_cm"] = round(shoulder_cm, 2)
    reliability["shoulder_cm"] = 1.0
    results["height_cm"] = height_cm

    cv2.imwrite(f"{dbg}/debug_all_measurements.png", debug_img)

    overall = sum(reliability.values()) / len(reliability)

    return {
        "measurements": results,
        "reliability": reliability,
        "overall_confidence": round(overall, 2),
        "debug_scan_id": scan_id,
    }
