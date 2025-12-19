import os
import uuid
import cv2
import numpy as np
import mediapipe as mp
from typing import Optional

TMP_DIR = os.path.join(os.path.dirname(__file__), "..", "..", "tmp")
os.makedirs(TMP_DIR, exist_ok=True)


def save_temp_image(data: bytes, filename: str) -> str:
    ext = os.path.splitext(filename)[1] or ".jpg"
    name = f"{uuid.uuid4().hex}{ext}"
    path = os.path.join(TMP_DIR, name)
    with open(path, "wb") as f:
        f.write(data)
    return path


_mp_selfie = None


def _get_mp_selfie():
    global _mp_selfie
    if _mp_selfie is None:
        _mp_selfie = mp.solutions.selfie_segmentation.SelfieSegmentation(
            model_selection=1
        )
    return _mp_selfie


def mp_segment_person(image: np.ndarray) -> Optional[np.ndarray]:
    selfie = _get_mp_selfie()
    rgb = cv2.cvtColor(image, cv2.COLOR_BGR2RGB)
    res = selfie.process(rgb)

    if res.segmentation_mask is None:
        return None

    thresh = np.mean(res.segmentation_mask) + 0.05
    return (res.segmentation_mask > thresh).astype(np.uint8) * 255


def clean_mask(mask: np.ndarray) -> Optional[np.ndarray]:
    if mask is None:
        return None

    k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (9, 9))
    mask = cv2.morphologyEx(mask, cv2.MORPH_CLOSE, k, iterations=2)

    cnts, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    if not cnts:
        return None

    largest = max(cnts, key=cv2.contourArea)
    out = np.zeros_like(mask)
    cv2.drawContours(out, [largest], -1, 255, -1)

    return out


def get_person_mask(img: np.ndarray) -> Optional[np.ndarray]:
    mask = mp_segment_person(img)
    mask = clean_mask(mask)

    if mask is None:
        return None

    if np.count_nonzero(mask) < img.shape[0] * img.shape[1] * 0.05:
        return None

    return mask
