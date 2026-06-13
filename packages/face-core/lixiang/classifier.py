"""DimensionClassifier — maps FaceMetrics to A/B/C personality dimensions."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Literal

from .extractor import FaceMetrics, THRESHOLDS

FaceShapeDim = Literal["A", "B", "C"]
BrowEyeDim = Literal["strongBrow_softEye", "softBrow_sharpEye", "bothSoft"]
NoseEarDim = Literal["noseStrong", "earStrong", "balanced"]
LipChinDim = Literal["lipStrong", "chinStrong", "balanced"]


@dataclass
class FaceDimensions:
    face_shape: FaceShapeDim
    brow_eye: BrowEyeDim
    nose_ear: NoseEarDim
    lip_chin: LipChinDim

    def to_dict(self) -> dict:
        return {
            "faceShape": self.face_shape,
            "browEye": self.brow_eye,
            "noseEar": self.nose_ear,
            "lipChin": self.lip_chin,
        }


def classify_face_shape(metrics: FaceMetrics) -> FaceShapeDim:
    t = THRESHOLDS
    name = metrics.face_shape_name
    if name in ("圆脸", "鹅蛋脸"):
        return "A"
    if name == "方脸" or metrics.jaw_angle < t["jaw_angle_sharp_max"]:
        return "B"
    if name in ("长脸", "心形脸") or metrics.face_ratio >= t["face_ratio_long_min"]:
        return "C"
    if metrics.temple_cheek_jaw[2] > t["jaw_wide_ratio_min"]:
        return "B"
    return "A"


def classify_brow_eye(metrics: FaceMetrics) -> BrowEyeDim:
    t = THRESHOLDS
    brow_strong = abs(metrics.brow_slope) > t["brow_flat_slope_max"]
    eye_sharp = (
        metrics.eye_tilt_left < -1 or metrics.eye_tilt_right < -1
        or metrics.eye_width_ratio > t["eye_width_long_ratio_min"]
    )
    eye_soft = metrics.eye_width_ratio < t["eye_width_short_ratio_max"]
    if brow_strong and eye_soft:
        return "strongBrow_softEye"
    if not brow_strong and eye_sharp:
        return "softBrow_sharpEye"
    return "bothSoft"


def classify_nose_ear(metrics: FaceMetrics) -> NoseEarDim:
    t = THRESHOLDS
    if metrics.nose_prominence > t["nose_prominent_ratio_min"]:
        return "noseStrong"
    return "balanced"


def classify_lip_chin(metrics: FaceMetrics) -> LipChinDim:
    t = THRESHOLDS
    lip_full = metrics.lip_thickness_ratio > t["lip_full_ratio_min"]
    chin_strong = (
        metrics.jaw_angle < t["jaw_angle_sharp_max"]
        or metrics.temple_cheek_jaw[2] > t["jaw_wide_ratio_min"]
    )
    if lip_full and metrics.chin_narrow_ratio <= t["chin_narrow_ratio_max"]:
        return "lipStrong"
    if metrics.lip_thickness_ratio < t["lip_thin_ratio_max"] and chin_strong:
        return "chinStrong"
    return "balanced"


def classify_dimensions(metrics: FaceMetrics) -> FaceDimensions:
    return FaceDimensions(
        face_shape=classify_face_shape(metrics),
        brow_eye=classify_brow_eye(metrics),
        nose_ear=classify_nose_ear(metrics),
        lip_chin=classify_lip_chin(metrics),
    )
