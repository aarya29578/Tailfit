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


@router.post("/measure/two")
async def measure_two(
    front: UploadFile = File(...),
    side: UploadFile = File(...),
    height: float = Form(...),
    height_unit: str = Form("cm"),
):
    # --------------------------------------------------
    # HEIGHT NORMALIZATION
    # --------------------------------------------------
    height_cm = (
        float(height) * 30.48
        if height_unit.lower() in ["ft", "feet"]
        else float(height)
    )

    if height_cm <= 0:
        raise HTTPException(status_code=400, detail="Height must be positive.")

    # --------------------------------------------------
    # SAVE TEMP IMAGES
    # --------------------------------------------------
    f_path = save_temp_image(await front.read(), "front.jpg")
    s_path = save_temp_image(await side.read(), "side.jpg")

    try:
        # --------------------------------------------------
        # LOAD FRONT IMAGE (FOR SCALE)
        # --------------------------------------------------
        front_img = cv2.imread(f_path)
        if front_img is None:
            raise ValueError("Failed to load front image.")

        # --------------------------------------------------
        # POSE DETECTION
        # --------------------------------------------------
        lm_front = detect_pose_landmarks(f_path)
        lm_side = detect_pose_landmarks(s_path)

        if lm_front is None:
            raise ValueError("Front pose not detected.")
        if lm_side is None:
            raise ValueError("Side pose not detected.")

        # --------------------------------------------------
        # SCALE ESTIMATION (HEIGHT + A4)
        # --------------------------------------------------
        scale_result = estimate_scale_from_landmarks(
            front_landmarks=lm_front,
            side_landmarks=lm_side,
            back_landmarks=None,
            height_cm=height_cm,
            front_image=front_img,
        )

        if scale_result is None:
            return JSONResponse(
                status_code=200,
                content={
                    "error": "Scale estimation failed",
                    "fused_measurements": None,
                    "fused_confidences": None,
                },
            )

        mm_per_px, scale_confidence = scale_result

        # --------------------------------------------------
        # MEASUREMENT (RESTORED SHARP PIPELINE)
        # --------------------------------------------------
        result = compute_measurements_two_angle(
            front_path=f_path,
            side_path=s_path,
            front_lm=lm_front,
            side_lm=lm_side,
            height_cm=height_cm,
            mm_per_px=mm_per_px,
        )

        # 🔒 SAFE ACCESS (NO MORE KEYERROR EVER)
        measurements = result.get("measurements", {})
        confidences = result.get("reliability", {})

        return {
            "fused_measurements": measurements,
            "fused_confidences": confidences,
            "overall_confidence": result.get("overall_confidence", 0.0),
            "scale": {
                "source": "A4 + HEIGHT",
                "confidence": round(scale_confidence, 3),
            },
            "height_cm": height_cm,
            "debug_scan_id": result.get("debug_scan_id"),
        }

    except Exception as e:
        return JSONResponse(
            status_code=500,
            content={
                "error": str(e),
                "trace": traceback.format_exc(),
            },
        )

    finally:
        # --------------------------------------------------
        # CLEANUP
        # --------------------------------------------------
        for p in (f_path, s_path):
            try:
                os.remove(p)
            except:
                pass
