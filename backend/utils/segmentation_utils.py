import cv2
import numpy as np
import mediapipe as mp

mp_selfie = mp.solutions.selfie_segmentation


class SelfieSegmenter:
    def __init__(self, model_selection=1):
        # model_selection=1 → higher quality (slightly slower, better edges)
        self.segmenter = mp_selfie.SelfieSegmentation(
            model_selection=model_selection
        )

    def get_mask(self, image_bgr: np.ndarray, threshold=0.5) -> np.ndarray:
        """
        Returns:
            Binary mask (uint8): 255 = body, 0 = background
        """
        rgb = cv2.cvtColor(image_bgr, cv2.COLOR_BGR2RGB)
        result = self.segmenter.process(rgb)

        if result.segmentation_mask is None:
            return None

        mask = result.segmentation_mask
        binary = (mask > threshold).astype(np.uint8) * 255

        return binary
