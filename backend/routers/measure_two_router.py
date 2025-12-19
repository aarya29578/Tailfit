from fastapi import APIRouter, File, UploadFile, Form, HTTPException
from fastapi.responses import JSONResponse
import traceback
import os
import cv2

from backend.utils.image_utils import save_temp_image
from backend.utils.pose_utils import detect_pose_landmarks
from backend.utils.measurement_math import compute_measurements_two_angle
from backend.utils.scale_estimator import estimate_scale_from_landmarks

router = APIRouter()


def pose_quality_ok(landmarks, min_visibility=0.5):
    if not landmarks:
        return False
    visible = [lm for lm in landmarks if lm.get("visibility", 0) >= min_visibility]
    return len(visible) >= 18


@router.post("/measure/two")
async def measure_two(
    front: UploadFile = File(...),
    side: UploadFile = File(...),
    height: float = Form(...),
    height_unit: str = Form("cm"),
):
    height_cm = height * 30.48 if height_unit in ("ft", "feet") else height
    if height_cm <= 0:
        raise HTTPException(400, "Height must be positive")

    f_path = save_temp_image(await front.read(), "front.jpg")
    s_path = save_temp_image(await side.read(), "side.jpg")

    try:
        front_img = cv2.imread(f_path)
        if front_img is None:
            raise ValueError("Invalid front image")

        lm_front = detect_pose_landmarks(f_path)
        lm_side = detect_pose_landmarks(s_path)

        if not pose_quality_ok(lm_front):
            raise ValueError("Front pose too weak")
        if not pose_quality_ok(lm_side):
            raise ValueError("Side pose too weak")

        scale = estimate_scale_from_landmarks(
            front_landmarks=lm_front,
            side_landmarks=lm_side,
            back_landmarks=None,
            height_cm=height_cm,
            front_image=front_img,
        )

        if scale is None:
            raise ValueError("Scale estimation failed")

        mm_per_px, scale_confidence = scale

        result = compute_measurements_two_angle(
            f_path,
            s_path,
            lm_front,
            lm_side,
            height_cm,
            mm_per_px,
        )

        return {
            "fused_measurements": result["measurements"],
            "fused_confidences": result["reliability"],
            "overall_confidence": result["overall_confidence"],
            "scale": {
                "source": "A4 + HEIGHT",
                "confidence": round(scale_confidence, 3),
            },
            "height_cm": height_cm,
            "debug_scan_id": result["debug_scan_id"],
        }

    except Exception as e:
        return JSONResponse(
            status_code=500,
            content={"error": str(e), "trace": traceback.format_exc()},
        )

    finally:
        for p in (f_path, s_path):
            try:
                os.remove(p)
            except:
                pass
