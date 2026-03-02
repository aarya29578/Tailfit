import cv2
import numpy as np
from paddleocr import PaddleOCR

# Load OCR detector once (DB model)
ocr = PaddleOCR(use_angle_cls=False, det=True, rec=False)

def detect_rectangle_ai(image_path: str):
    """
    Uses PaddleOCR DB detection to find rectangular objects.
    Returns 4 points (ordered) or None.
    """

    # Read image
    img = cv2.imread(image_path)
    if img is None:
        return None

    # Run detection
    result = ocr.ocr(image_path, cls=False)
    if not result or len(result) == 0:
        return None

    # DB returns multiple text areas; we take the largest box (rectangle-like)
    candidates = []
    for line in result:
        for box, _ in line:
            box = np.array(box).reshape(4,2)
            area = cv2.contourArea(box.astype(np.float32))
            if area > 2000:
                candidates.append((area, box))

    if not candidates:
        return None

    # Pick biggest detected region
    candidates.sort(reverse=True, key=lambda x: x[0])
    _, box = candidates[0]

    # Order the points (tl, tr, br, bl)
    rect = order_points(box)

    return rect
.


def order_points(pts):
    rect = np.zeros((4, 2), dtype="float32")

    s = pts.sum(axis=1)
    rect[0] = pts[np.argmin(s)]
    rect[2] = pts[np.argmax(s)]

    diff = np.diff(pts, axis=1)
    rect[1] = pts[np.argmin(diff)]
    rect[3] = pts[np.argmax(diff)]

    return rect
