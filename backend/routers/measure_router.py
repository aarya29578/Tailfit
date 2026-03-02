from fastapi import APIRouter, File, UploadFile, Form, HTTPException
from fastapi.responses import JSONResponse
import traceback
import os
import cv2

from utils.image_utils import save_temp_image
from utils.pose_utils import detect_pose_landmarks
from utils.measurement_math import compute_measurements_two_angle
from utils.scale_estimator import estimate_scale_from_landmarks

router = APIRouter()


@router.post("/measure/two")
async def measure_two(
    front: UploadFile = File(...),
    side: UploadFile = File(...),
    height: float = Form(...),
    height_unit: str = Form("cm"),
):
    """
    Two-angle body measurement endpoint.
    Uses ONLY CV-based measurement pipeline (edges + segmentation).
    """

    # --------------------------------------------------
    # HEIGHT NORMALIZATION
    # --------------------------------------------------
    height_cm = (
        float(height) * 30.48
        if height_unit.lower() in ("ft", "feet")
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
            raise RuntimeError("Failed to load front image.")

        # --------------------------------------------------
        # POSE DETECTION
        # --------------------------------------------------
        lm_front = detect_pose_landmarks(f_path)
        lm_side = detect_pose_landmarks(s_path)

        if lm_front is None:
            raise RuntimeError("Front pose not detected.")
        if lm_side is None:
            raise RuntimeError("Side pose not detected.")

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
            raise RuntimeError("Scale estimation failed.")

        mm_per_px, scale_confidence = scale_result

        # --------------------------------------------------
        # MEASUREMENT (SINGLE SOURCE OF TRUTH)
        # --------------------------------------------------
        result = compute_measurements_two_angle(
            front_path=f_path,
            side_path=s_path,
            front_lm=lm_front,
            side_lm=lm_side,
            height_cm=height_cm,
            mm_per_px=mm_per_px,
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
            content={
                "error": str(e),
                "trace": traceback.format_exc(),
            },
        )

    finally:
        # --------------------------------------------------
        # CLEANUP TEMP FILES
        # --------------------------------------------------
        for p in (f_path, s_path):
            try:
                os.remove(p)
            except Exception:
                pass
