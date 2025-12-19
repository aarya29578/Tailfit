from fastapi import APIRouter, File, UploadFile, Form
from fastapi.responses import JSONResponse
from backend.utils.image_utils import save_temp_image
import backend.utils.image_utils as img_utils
from backend.utils.ocr_utils import extract_measurements_from_handwritten
import time

router = APIRouter()


@router.post("/ocr_notes")
async def ocr_notes(image: UploadFile = File(...), userId: str = Form(None)):
    start = time.time()
    image_bytes = await image.read()
    temp_path = save_temp_image(image_bytes, image.filename)

    extracted = extract_measurements_from_handwritten(temp_path)

    elapsed = time.time() - start
    return JSONResponse(status_code=200, content={
        "extracted": extracted,
        "processing_ms": int(elapsed*1000),
        "userId": userId,
    })
