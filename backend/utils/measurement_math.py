import math
import os
import time
import cv2
import mediapipe as mp
from typing import List, Dict

from backend.utils.image_utils import get_person_mask

PI = math.pi
mp_pose = mp.solutions.pose


# ----------------- HELPERS -----------------

def _find(lms, idx):
    return next(l for l in lms if l["index"] == idx)


def ellipse_circumference(w_mm, d_mm):
    return PI * (w_mm + d_mm)


def walk_to_edge(edges, x, y, direction, max_dist_px):
    step = -1 if direction == "left" else 1
    h, w = edges.shape

    for i in range(1, int(max_dist_px)):
        xx = int(x + i * step)
        if xx < 0 or xx >= w:
            break
        if edges[int(y), xx] > 0:
            return xx
    return None


def joint_width_with_conf(edges, cx, cy, max_dist_px, vband=8):
    vals, valid, total = [], 0, 0

    for dy in range(-vband, vband + 1, 2):
        y = int(cy + dy)
        if y < 0 or y >= edges.shape[0]:
            continue

        total += 1
        l = walk_to_edge(edges, cx, y, "left", max_dist_px)
        r = walk_to_edge(edges, cx, y, "right", max_dist_px)

        if l is not None and r is not None:
            w = r - l
            if 20 < w < max_dist_px * 2:
                vals.append(w)
                valid += 1

    if not vals:
        return None, 0.0

    vals.sort()
    return vals[len(vals) // 2], valid / max(total, 1)


def pick_best_limb(edges, lm_a, lm_b, max_dist_px):
    cx = (lm_a["x_px"] + lm_b["x_px"]) / 2
    cy = (lm_a["y_px"] + lm_b["y_px"]) / 2
    return joint_width_with_conf(edges, cx, cy, max_dist_px)


# ----------------- EDGE PIPELINE -----------------

def extract_body_edges(img):
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    gray = cv2.equalizeHist(gray)
    blur = cv2.GaussianBlur(gray, (3, 3), 0)

    edges = cv2.Canny(blur, 50, 120)

    mask = get_person_mask(img)
    if mask is None:
        return None

    edges = cv2.bitwise_and(edges, edges, mask=mask)

    kernel = cv2.getStructuringElement(cv2.MORPH_RECT, (3, 3))
    edges = cv2.morphologyEx(edges, cv2.MORPH_CLOSE, kernel, iterations=1)

    return edges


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
    dbg = f"debug/{scan_id}"
    os.makedirs(dbg, exist_ok=True)

    front = cv2.imread(front_path)
    side = cv2.imread(side_path)
    if front is None or side is None:
        raise ValueError("Image not found")

    edges_f = extract_body_edges(front)
    edges_s = extract_body_edges(side)

    cv2.imwrite(f"{dbg}/front_edges.png", edges_f)
    cv2.imwrite(f"{dbg}/side_edges.png", edges_s)

    results, reliability = {}, {}

    # ---------- CORE LANDMARKS ----------
    lsh, rsh = _find(front_lm, 11), _find(front_lm, 12)
    lhip, rhip = _find(front_lm, 23), _find(front_lm, 24)

    cx_sh = (lsh["x_px"] + rsh["x_px"]) / 2
    cy_sh = (lsh["y_px"] + rsh["y_px"]) / 2
    cx_hip = (lhip["x_px"] + rhip["x_px"]) / 2
    cy_hip = (lhip["y_px"] + rhip["y_px"]) / 2

    shoulder_px = abs(lsh["x_px"] - rsh["x_px"])
    shoulder_cm = (shoulder_px * mm_per_px) / 10

    # ================= CHEST =================
    fw, fc = joint_width_with_conf(edges_f, cx_sh, cy_sh, shoulder_px * 0.6)
    sd, sc = joint_width_with_conf(edges_s, cx_sh, cy_sh, shoulder_px * 0.5)

    if fw and sd:
        chest = ellipse_circumference(fw * mm_per_px, sd * mm_per_px) / 10
        chest = min(chest, shoulder_cm * 2.2)
        results["chest_cm"] = round(chest, 2)
        reliability["chest_cm"] = round(min(fc, sc), 2)
    else:
        results["chest_cm"] = 0.0
        reliability["chest_cm"] = 0.0

    # ================= WAIST =================
    wy = cy_sh + 0.45 * (cy_hip - cy_sh)
    fw, fc = joint_width_with_conf(edges_f, cx_hip, wy, shoulder_px * 0.55)
    sd, sc = joint_width_with_conf(edges_s, cx_hip, wy, shoulder_px * 0.5)

    if fw and sd:
        waist = ellipse_circumference(fw * mm_per_px, sd * mm_per_px) / 10
        waist = min(waist, shoulder_cm * 2.0)
        results["waist_cm"] = round(waist, 2)
        reliability["waist_cm"] = round(min(fc, sc), 2)
    else:
        results["waist_cm"] = 0.0
        reliability["waist_cm"] = 0.0

    # ================= HIP (WITH FALLBACK) =================
    hy = cy_hip + 0.1 * (cy_hip - cy_sh)
    fw, fc = joint_width_with_conf(edges_f, cx_hip, hy, shoulder_px * 0.65)
    sd, sc = joint_width_with_conf(edges_s, cx_hip, hy, shoulder_px * 0.55)

    if fw and sd:
        hip = ellipse_circumference(fw * mm_per_px, sd * mm_per_px) / 10
        results["hip_cm"] = round(min(hip, shoulder_cm * 2.3), 2)
        reliability["hip_cm"] = round(min(fc, sc), 2)
    elif fw:
        hip = PI * (fw * mm_per_px) / 10
        results["hip_cm"] = round(min(hip, shoulder_cm * 2.3), 2)
        reliability["hip_cm"] = 0.6
    else:
        results["hip_cm"] = 0.0
        reliability["hip_cm"] = 0.0

    # ================= BICEP (ONE ARM ONLY) =================
    lw, lc = pick_best_limb(edges_f, _find(front_lm,11), _find(front_lm,13), shoulder_px*0.35)
    rw, rc = pick_best_limb(edges_f, _find(front_lm,12), _find(front_lm,14), shoulder_px*0.35)

    w, c = (lw, lc) if lc >= rc else (rw, rc)
    if w:
        results["bicep_cm"] = round(PI * (w * mm_per_px) / 10, 2)
        reliability["bicep_cm"] = round(c, 2)

    # ================= THIGH (ONE LEG ONLY) =================
    lw, lc = pick_best_limb(edges_f, _find(front_lm,23), _find(front_lm,25), shoulder_px*0.45)
    rw, rc = pick_best_limb(edges_f, _find(front_lm,24), _find(front_lm,26), shoulder_px*0.45)

    w, c = (lw, lc) if lc >= rc else (rw, rc)
    if w:
        results["thigh_cm"] = round(PI * (w * mm_per_px) / 10, 2)
        reliability["thigh_cm"] = round(c, 2)

    # ================= CALF (ONE LEG ONLY) =================
    lw, lc = pick_best_limb(edges_f, _find(front_lm,25), _find(front_lm,27), shoulder_px*0.3)
    rw, rc = pick_best_limb(edges_f, _find(front_lm,26), _find(front_lm,28), shoulder_px*0.3)

    w, c = (lw, lc) if lc >= rc else (rw, rc)
    if w:
        results["calf_cm"] = round(PI * (w * mm_per_px) / 10, 2)
        reliability["calf_cm"] = round(c, 2)

    # ---------- FIXED ----------
    results["shoulder_cm"] = round(shoulder_cm, 2)
    reliability["shoulder_cm"] = 1.0
    results["height_cm"] = height_cm

    overall = sum(reliability.values()) / len(reliability)

    return {
        "measurements": results,
        "reliability": reliability,
        "overall_confidence": round(overall, 2),
        "debug_scan_id": scan_id,
    }
