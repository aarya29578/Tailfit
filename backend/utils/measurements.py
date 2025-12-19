import numpy as np
from typing import List, Dict, Any

# MediaPipe Pose landmark indices commonly used
LANDMARKS = {
    'nose': 0,
    'left_shoulder': 11,
    'right_shoulder': 12,
    'left_hip': 23,
    'right_hip': 24,
    'left_wrist': 15,
    'right_wrist': 16,
    'left_ankle': 27,
    'right_ankle': 28,
    'left_elbow': 13,
    'right_elbow': 14,
}


def apply_homography_to_point(pt, H):
    """Apply homography H to a single (x,y) pixel point to map into mm-plane."""
    x, y = pt
    vec = np.array([x, y, 1.0])
    res = H.dot(vec)
    if res[2] == 0:
        return None
    xx = res[0] / res[2]
    yy = res[1] / res[2]
    return (float(xx), float(yy))


def compute_measurements_from_landmarks(landmarks: List[Dict[str, Any]], homography, referenceType='card') -> Dict[str, Any]:
    """
    Given pose landmarks (with pixel coords) and homography mapping pixel->mm-plane, compute body measurements.
    Returns measurements dict and confidence info.
    """
    # convert landmarks to dict by index
    lm_map = {int(l['index']): l for l in landmarks}

    def get_pt(name):
        idx = LANDMARKS.get(name)
        if idx is None or idx not in lm_map:
            return None
        l = lm_map[idx]
        return (l['x_px'], l['y_px'], l['visibility'])

    # Apply homography to keypoints to get mm coordinates
    def trans(name):
        p = get_pt(name)
        if p is None: return None
        mapped = apply_homography_to_point((p[0], p[1]), homography)
        return (mapped[0], mapped[1], p[2]) if mapped is not None else None

    left_sh = trans('left_shoulder')
    right_sh = trans('right_shoulder')
    left_hip = trans('left_hip')
    right_hip = trans('right_hip')
    left_ankle = trans('left_ankle')
    right_ankle = trans('right_ankle')
    left_wrist = trans('left_wrist')
    right_wrist = trans('right_wrist')
    nose = trans('nose')

    measurements = {}
    confidences = {}

    # Helper to compute euclidean in mm
    def dist(a,b):
        if a is None or b is None: return None
        return float(np.linalg.norm(np.array([a[0], a[1]]) - np.array([b[0], b[1]])))

    # Height: approximate from nose (head) to average of ankles
    ankles = None
    if left_ankle and right_ankle:
        ankles = ((left_ankle[0]+right_ankle[0])/2.0, (left_ankle[1]+right_ankle[1])/2.0)
    elif left_ankle:
        ankles = (left_ankle[0], left_ankle[1])
    elif right_ankle:
        ankles = (right_ankle[0], right_ankle[1])

    height_mm = None
    if nose and ankles:
        height_mm = dist(nose, (ankles[0], ankles[1], 1.0))
        measurements['height_cm'] = round(height_mm/10.0,2) if height_mm else None
        confidences['height'] = float(nose[2]) if nose else 0.0
    else:
        measurements['height_cm'] = None
        confidences['height'] = 0.0

    # Shoulder width
    sh_width = dist(left_sh, right_sh)
    measurements['shoulders_cm'] = round(sh_width/10.0,2) if sh_width else None
    confidences['shoulders'] = float(((left_sh[2] if left_sh else 0.0) + (right_sh[2] if right_sh else 0.0))/2.0) if (left_sh or right_sh) else 0.0

    # Chest (approx between shoulders at mid-torso) - use shoulders as proxy
    measurements['chest_cm'] = measurements['shoulders_cm']
    confidences['chest'] = confidences['shoulders']

    # Waist (between hips)
    waist = dist(left_hip, right_hip)
    measurements['waist_cm'] = round(waist/10.0,2) if waist else None
    confidences['waist'] = float(((left_hip[2] if left_hip else 0.0) + (right_hip[2] if right_hip else 0.0))/2.0) if (left_hip or right_hip) else 0.0

    # Hips ~ waist for simplicity
    measurements['hips_cm'] = measurements['waist_cm']
    confidences['hips'] = confidences['waist']

    # Arm length: shoulder to wrist
    left_arm = dist(left_sh, left_wrist)
    right_arm = dist(right_sh, right_wrist)
    arm_len = None
    if left_arm and right_arm:
        arm_len = (left_arm + right_arm) / 2.0
    else:
        arm_len = left_arm or right_arm
    measurements['arm_length_cm'] = round(arm_len/10.0,2) if arm_len else None
    confidences['arm_length'] = float(((left_wrist[2] if left_wrist else 0.0) + (right_wrist[2] if right_wrist else 0.0))/2.0) if (left_wrist or right_wrist) else 0.0

    # Leg length: hip to ankle
    left_leg = dist(left_hip, left_ankle)
    right_leg = dist(right_hip, right_ankle)
    leg_len = None
    if left_leg and right_leg:
        leg_len = (left_leg + right_leg) / 2.0
    else:
        leg_len = left_leg or right_leg
    measurements['leg_length_cm'] = round(leg_len/10.0,2) if leg_len else None
    confidences['leg_length'] = float(((left_ankle[2] if left_ankle else 0.0) + (right_ankle[2] if right_ankle else 0.0))/2.0) if (left_ankle or right_ankle) else 0.0

    # Return pose keypoints as provided and scale estimate (mm/pixel) - attempt to estimate scale from homography mapping: if homography maps unit pixel difference to mm not known here; earlier caller can compute
    # For now we return None for scale_mm_per_pixel (caller computed from reference corners)
    pose_keypoints = []
    for l in landmarks:
        pose_keypoints.append({
            'index': l['index'], 'x_px': l['x_px'], 'y_px': l['y_px'], 'visibility': l['visibility']
        })

    overall_conf = float(np.mean(list(confidences.values()))) if confidences else 0.0

    return {
        'measurements': measurements,
        'confidence': confidences,
        'pose_keypoints': pose_keypoints,
        'scale_mm_per_pixel': None,
        'overall_confidence': overall_conf,
    }
