# backend/routers/validate_router.py

from fastapi import APIRouter, File, UploadFile
from fastapi.responses import JSONResponse
from typing import Optional

# ✅ FIXED IMPORTS (NO backend.)
from utils.image_utils import save_temp_image
from utils.pose_utils import detect_pose_landmarks
from utils.pose_validator import validate_front_pose

router = APIRouter()


@router.post("/validate/front")
async def validate_front(image: UploadFile = File(...)):
    """
    Validate if the user is correctly standing for FRONT pose.
    """

    image_bytes = await image.read()
    temp_path = save_temp_image(image_bytes, image.filename)

    # Detect pose
    landmarks = detect_pose_landmarks(temp_path)
    if landmarks is None:
        return JSONResponse(
            status_code=422,
            content={
                "ok": False,
                "reason": "Pose not detected.",
                "tips": ["Ensure your full body is visible."]
            }
        )

    # Validate posture using AI
    result = validate_front_pose(landmarks)

    return {
        "ok": result["ok"],
        "reasons": result["reasons"],
        "tips": result["tips"],
        "debug_landmarks": landmarks if not result["ok"] else None
    }
