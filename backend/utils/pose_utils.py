import mediapipe as mp
import cv2
from typing import List, Dict, Any

mp_pose = mp.solutions.pose


def detect_pose_landmarks(image_path: str) -> List[Dict[str, Any]]:
    im = cv2.imread(image_path)
    if im is None:
        return None

    h, w = im.shape[:2]
    rgb = cv2.cvtColor(im, cv2.COLOR_BGR2RGB)

    with mp_pose.Pose(
        static_image_mode=True,
        model_complexity=1,
        enable_segmentation=False
    ) as pose:

        results = pose.process(rgb)
        if not results.pose_landmarks:
            return None

        landmarks = []
        visible = 0

        for idx, lm in enumerate(results.pose_landmarks.landmark):
            if lm.visibility > 0.5:
                visible += 1

            landmarks.append({
                "index": idx,
                "x_px": lm.x * w,
                "y_px": lm.y * h,
                "visibility": lm.visibility,
            })

        # 🔒 POSE QUALITY GATE
        if visible < 18:  # < 60% body visible → reject
            return None

        return landmarks
