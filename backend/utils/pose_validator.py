# backend/utils/pose_validator.py

from typing import List, Dict, Any

# MediaPipe landmark indices
L = {
    "nose": 0,
    "left_shoulder": 11,
    "right_shoulder": 12,
    "left_hip": 23,
    "right_hip": 24,
    "left_ankle": 27,
    "right_ankle": 28,
}

def _get_lm(landmarks, idx):
    for lm in landmarks:
        if lm["index"] == idx:
            return lm
    return None


def validate_front_pose(landmarks: List[Dict[str, Any]]):
    """
    Validate if user is standing straight for the FRONT photo.
    Returns:
        { ok: bool, reasons: [...], tips: [...] }
    """

    reasons = []
    tips = []

    nose = _get_lm(landmarks, L["nose"])
    lsh = _get_lm(landmarks, L["left_shoulder"])
    rsh = _get_lm(landmarks, L["right_shoulder"])
    lhp = _get_lm(landmarks, L["left_hip"])
    rhp = _get_lm(landmarks, L["right_hip"])
    lank = _get_lm(landmarks, L["left_ankle"])
    rank = _get_lm(landmarks, L["right_ankle"])

    # ---------------------------------------------------------
    # 1️⃣ Full body visibility check
    # ---------------------------------------------------------
    if not lank or lank["visibility"] < 0.25:
        reasons.append("Left ankle not visible.")
        tips.append("Ensure your full legs are visible.")

    if not rank or rank["visibility"] < 0.25:
        reasons.append("Right ankle not visible.")
        tips.append("Move backward so full legs fit in frame.")

    # ---------------------------------------------------------
    # 2️⃣ Shoulders level check
    # ---------------------------------------------------------
    if lsh and rsh:
        dy = abs(lsh["y_px"] - rsh["y_px"])
        if dy > 50:  # too tilted
            reasons.append("Shoulders are not level.")
            tips.append("Stand straight and keep both shoulders even.")
    else:
        reasons.append("Shoulders not detected clearly.")
        tips.append("Ensure upper body is visible.")

    # ---------------------------------------------------------
    # 3️⃣ Center alignment check
    # ---------------------------------------------------------
    if nose and lsh and rsh:
        mid_shoulder_x = (lsh["x_px"] + rsh["x_px"]) / 2
        dx = abs(nose["x_px"] - mid_shoulder_x)
        if dx > 70:
            reasons.append("Body is rotated (not facing forward).")
            tips.append("Face directly toward the camera.")
    else:
        reasons.append("Head or shoulders not detected well.")

    # ---------------------------------------------------------
    # 4️⃣ Standing upright check
    # ---------------------------------------------------------
    if nose and lank and rank:
        avg_ankle_x = (lank["x_px"] + rank["x_px"]) / 2
        dx = abs(nose["x_px"] - avg_ankle_x)
        if dx > 80:
            reasons.append("You are leaning to one side.")
            tips.append("Stand straight and keep body centered.")
    
    ok = len(reasons) == 0

    return {
        "ok": ok,
        "reasons": reasons,
        "tips": tips,
    }
