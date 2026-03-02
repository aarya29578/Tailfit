"""
=========================================================
LEGACY LANDMARK-ONLY MEASUREMENT MODULE — DISABLED
=========================================================

This module previously computed body measurements using
only MediaPipe landmarks + homography.

❌ Keeping this active caused:
- Silent overwriting of CV-based measurements
- Incorrect bicep / thigh / calf values
- Missing debug visualizations
- Fixes appearing to "not work"

✅ All body measurements are now computed ONLY by:

    utils.measurement_math.compute_measurements_two_angle

This file is intentionally disabled to:
- prevent accidental reuse
- enforce a single measurement pipeline
- make debugging predictable

DO NOT add measurement logic here.
=========================================================
"""


def compute_measurements_from_landmarks(*args, **kwargs):
    """
    🚫 DISABLED FUNCTION

    Landmark-only measurements are deprecated.

    Use:
        utils.measurement_math.compute_measurements_two_angle
    """
    raise RuntimeError(
        "Legacy landmark-only measurements are DISABLED. "
        "Use utils.measurement_math.compute_measurements_two_angle instead."
    )
