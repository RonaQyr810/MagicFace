"""Face feature extraction — mirrors iOS HGFaceBeautyProportionAnalysis + 34 traits."""

from __future__ import annotations

import json
import math
from dataclasses import dataclass, field, asdict
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

from .landmarks import (
    INDICES,
    Point,
    angle_degrees,
    augment_hairline,
    get_point,
    horizontal_width,
    landmarks_from_normalized,
    slope,
)


def _load_thresholds() -> Dict[str, Any]:
    path = Path(__file__).parent / "thresholds.json"
    with open(path, encoding="utf-8") as f:
        return json.load(f)


THRESHOLDS = _load_thresholds()


@dataclass
class FaceMetrics:
    face_ratio: float = 0.0
    face_width: float = 0.0
    face_height: float = 0.0
    jaw_angle: float = 180.0
    court_ratios: List[float] = field(default_factory=lambda: [0.0, 0.0, 0.0])
    eye_segment_ratios: List[float] = field(default_factory=lambda: [0.0] * 5)
    temple_cheek_jaw: List[float] = field(default_factory=lambda: [1.0, 1.0, 1.0])
    brow_slope: float = 0.0
    eye_tilt_left: float = 0.0
    eye_tilt_right: float = 0.0
    eye_width_ratio: float = 0.0
    nose_prominence: float = 0.0
    nose_roundness: float = 0.0
    philtrum_ratio: float = 0.0
    lip_thickness_ratio: float = 0.0
    mouth_corner_tilt: float = 0.0
    chin_narrow_ratio: float = 0.0
    inner_eye_distance_ratio: float = 0.0
    brow_eye_distance_ratio: float = 0.0
    face_shape_name: str = "鹅蛋脸"
    active_traits: List[str] = field(default_factory=list)

    def to_vector(self) -> List[float]:
        return (
            self.court_ratios
            + self.eye_segment_ratios
            + self.temple_cheek_jaw
            + [
                self.face_ratio,
                self.jaw_angle / 180.0,
                self.brow_slope,
                self.eye_width_ratio,
                self.philtrum_ratio,
                self.lip_thickness_ratio,
                self.inner_eye_distance_ratio,
                self.brow_eye_distance_ratio,
            ]
        )


def _brow_line_y(pts: Dict[int, Point]) -> Optional[float]:
    l, r = pts.get(107), pts.get(336)
    if l and r:
        return (l.y + r.y) / 2
    for idx in (151, 55, 9):
        if idx in pts:
            return pts[idx].y
    return None


def _nose_base_y(pts: Dict[int, Point]) -> Optional[float]:
    for idx in (94, 2, 13, 1):
        if idx in pts:
            return pts[idx].y
    return None


def _forehead_y(pts: Dict[int, Point]) -> Optional[float]:
    if 10000 in pts:
        return pts[10000].y
    p10, p151 = pts.get(10), pts.get(151)
    if p10 and p151:
        dist = math.hypot(p10.x - p151.x, p10.y - p151.y)
        return p10.y - dist * 1.5
    return None


def _compute_three_courts(pts: Dict[int, Point]) -> Tuple[List[float], float, float, float]:
    """计算天庭 / 人庭 / 地格比例（传统称上中下三庭）。"""
    forehead = _forehead_y(pts)
    brow = _brow_line_y(pts)
    nose = _nose_base_y(pts)
    chin = pts.get(152)
    upper = middle = lower = 0.0
    if forehead is not None and brow is not None:
        upper = abs(brow - forehead)
    if brow is not None and nose is not None:
        middle = abs(nose - brow)
    if nose is not None and chin is not None:
        lower = abs(chin.y - nose)
    total = upper + middle + lower
    if total <= 0:
        return [0.0, 0.0, 0.0], upper, middle, lower
    return [upper / total, middle / total, lower / total], upper, middle, lower


def _five_eye_boundaries(pts: Dict[int, Point]) -> List[float]:
    groups = [
        [234, 127, 162],
        [33, 130],
        [133],
        [362],
        [263, 359],
        [454, 356],
    ]
    xs: List[float] = []
    for group in groups:
        for idx in group:
            if idx in pts:
                xs.append(pts[idx].x)
                break
    xs.sort()
    deduped: List[float] = []
    for x in xs:
        if deduped and abs(x - deduped[-1]) < 2:
            continue
        deduped.append(x)
    if len(deduped) >= 6:
        return deduped[:6]
    all_x = [p.x for p in pts.values()]
    if not all_x:
        return [float(i) for i in range(6)]
    min_x, max_x = min(all_x), max(all_x)
    return [min_x + (max_x - min_x) * i / 5 for i in range(6)]


def _compute_five_eyes(pts: Dict[int, Point]) -> List[float]:
    xs = _five_eye_boundaries(pts)
    widths = [abs(xs[i + 1] - xs[i]) for i in range(5)]
    total = sum(widths)
    if total <= 0:
        return [0.0] * 5
    return [w / total for w in widths]


def _infer_face_shape(
    temple_w: float, cheek_w: float, jaw_w: float, face_len: float
) -> str:
    cheek = max(cheek_w, 1.0)
    temple_ratio = temple_w / cheek
    jaw_ratio = jaw_w / cheek
    length_ratio = face_len / cheek
    t = THRESHOLDS
    if length_ratio > t["face_shape_length_ratio_long"]:
        return "长脸"
    if temple_ratio > t["face_shape_temple_ratio_heart"] and jaw_ratio < t["face_shape_jaw_ratio_heart"]:
        return "心形脸"
    if jaw_ratio > t["face_shape_jaw_ratio_square"]:
        return "方脸"
    if abs(cheek - jaw_w) / cheek < 0.09 and abs(temple_w - cheek) / cheek < 0.09:
        return "圆脸"
    return "鹅蛋脸"


def _detect_traits(metrics: FaceMetrics) -> List[str]:
    from .traits import detect_traits_with_ids

    return [t["name"] for t in detect_traits_with_ids(metrics)]


def extract_from_landmarks(
    pts: Dict[int, Point], image_w: float, image_h: float
) -> FaceMetrics:
    """Extract all metrics from a landmark dict."""
    augment_hairline(pts, image_w, image_h)

    temple_w = horizontal_width(pts, 162, 356) or 0.0
    cheek_w = horizontal_width(pts, 234, 454) or temple_w
    jaw_w = horizontal_width(pts, 172, 397) or cheek_w * 0.88
    chin_seg = None
    if 148 in pts and 377 in pts:
        chin_seg = abs(pts[377].x - pts[148].x)
    chin_w = chin_seg or jaw_w * 0.35

    court_ratios, upper, middle, lower = _compute_three_courts(pts)
    face_height = upper + middle + lower
    if face_height <= 0:
        forehead = _forehead_y(pts)
        chin = pts.get(152)
        if forehead is not None and chin is not None:
            face_height = abs(chin.y - forehead)
    face_width = max(temple_w, cheek_w, jaw_w, 1.0)
    face_ratio = face_height / face_width if face_width > 0 else 0.0

    jaw_l, jaw_r, chin = pts.get(172), pts.get(397), pts.get(152)
    jaw_angle = 180.0
    if jaw_l and jaw_r and chin:
        jaw_angle = angle_degrees(jaw_l, chin, jaw_r)

    cheek_base = max(cheek_w, 1.0)
    temple_cheek_jaw = [temple_w / cheek_base, 1.0, jaw_w / cheek_base]

    brow_l, brow_r = pts.get(107), pts.get(336)
    brow_slope = slope(brow_l, brow_r) if brow_l and brow_r else 0.0

    eye_ol, eye_il = pts.get(33), pts.get(133)
    eye_or, eye_ir = pts.get(263), pts.get(362)
    eye_tilt_left = (eye_ol.y - eye_il.y) if eye_ol and eye_il else 0.0
    eye_tilt_right = (eye_or.y - eye_ir.y) if eye_or and eye_ir else 0.0
    eye_w = 0.0
    if eye_ol and eye_il:
        eye_w = max(eye_w, abs(eye_ol.x - eye_il.x))
    if eye_or and eye_ir:
        eye_w = max(eye_w, abs(eye_or.x - eye_ir.x))
    eye_width_ratio = eye_w / face_width if face_width > 0 else 0.0

    nose_tip, nose_bridge = pts.get(1), pts.get(6)
    nose_prominence = 0.0
    if nose_tip and nose_bridge:
        nose_prominence = abs(nose_tip.x - nose_bridge.x) / face_width

    nostril_l, nostril_r = pts.get(31), pts.get(35)
    nose_roundness = 0.0
    if nose_tip and nostril_l and nostril_r:
        nw = abs(nostril_r.x - nostril_l.x)
        nh = abs(nose_tip.y - (nose_bridge.y if nose_bridge else nose_tip.y))
        nose_roundness = nh / nw if nw > 0 else 0.0

    nose_base = _nose_base_y(pts)
    upper_lip = pts.get(13)
    philtrum_ratio = 0.0
    if nose_base is not None and upper_lip and face_height > 0:
        philtrum_ratio = abs(upper_lip.y - nose_base) / face_height

    lower_lip = pts.get(17)
    lip_thickness_ratio = 0.0
    if upper_lip and lower_lip and face_height > 0:
        lip_thickness_ratio = abs(lower_lip.y - upper_lip.y) / face_height

    mouth_l, mouth_r = pts.get(61), pts.get(291)
    mouth_corner_tilt = 0.0
    if mouth_l and mouth_r and upper_lip and lower_lip:
        center_y = (upper_lip.y + lower_lip.y) / 2
        avg_corner_y = (mouth_l.y + mouth_r.y) / 2
        mouth_corner_tilt = center_y - avg_corner_y

    chin_narrow_ratio = chin_w / jaw_w if jaw_w > 0 else 1.0

    inner_dist = 0.0
    if eye_il and eye_ir:
        inner_dist = abs(eye_ir.x - eye_il.x)
    inner_eye_distance_ratio = inner_dist / face_width if face_width > 0 else 0.0

    brow_y = _brow_line_y(pts)
    brow_eye_distance_ratio = 0.0
    if brow_y is not None and eye_il and face_height > 0:
        brow_eye_distance_ratio = abs(eye_il.y - brow_y) / face_height

    face_shape = _infer_face_shape(temple_w, cheek_w, jaw_w, face_height)

    metrics = FaceMetrics(
        face_ratio=face_ratio,
        face_width=face_width,
        face_height=face_height,
        jaw_angle=jaw_angle,
        court_ratios=court_ratios,
        eye_segment_ratios=_compute_five_eyes(pts),
        temple_cheek_jaw=temple_cheek_jaw,
        brow_slope=brow_slope,
        eye_tilt_left=eye_tilt_left,
        eye_tilt_right=eye_tilt_right,
        eye_width_ratio=eye_width_ratio,
        nose_prominence=nose_prominence,
        nose_roundness=nose_roundness,
        philtrum_ratio=philtrum_ratio,
        lip_thickness_ratio=lip_thickness_ratio,
        mouth_corner_tilt=mouth_corner_tilt,
        chin_narrow_ratio=chin_narrow_ratio,
        inner_eye_distance_ratio=inner_eye_distance_ratio,
        brow_eye_distance_ratio=brow_eye_distance_ratio,
        face_shape_name=face_shape,
    )
    metrics.active_traits = _detect_traits(metrics)
    return metrics


def extract_from_normalized_landmarks(
    normalized: List[Tuple[float, float]], image_w: float, image_h: float
) -> FaceMetrics:
    pts = landmarks_from_normalized(normalized, image_w, image_h)
    return extract_from_landmarks(pts, image_w, image_h)


def extract_from_image(image_path: str) -> FaceMetrics:
    """Extract features using MediaPipe Face Landmarker."""
    try:
        import mediapipe as mp
        from mediapipe.tasks import python as mp_python
        from mediapipe.tasks.python import vision
        import numpy as np
        from PIL import Image
    except ImportError as e:
        raise RuntimeError(
            "mediapipe and Pillow required for image extraction. "
            "pip install mediapipe pillow numpy"
        ) from e

    model_candidates = [
        Path(__file__).parent.parent / "models" / "face_landmarker.task",
        Path(__file__).parent.parent.parent.parent.parent
        / "Documents"
        / "ios"
        / "huaga-scan3d"
        / "MediaPipe"
        / "face_landmarker.task",
    ]
    model_path = None
    for c in model_candidates:
        if c.exists():
            model_path = str(c)
            break
    if not model_path:
        raise FileNotFoundError(
            "face_landmarker.task not found. Place it in packages/face-core/models/"
        )

    base_options = mp_python.BaseOptions(model_asset_path=model_path)
    options = vision.FaceLandmarkerOptions(
        base_options=base_options,
        running_mode=vision.RunningMode.IMAGE,
        num_faces=1,
        min_face_detection_confidence=0.5,
        min_face_presence_confidence=0.5,
        min_tracking_confidence=0.5,
        output_face_blendshapes=False,
        output_facial_transformation_matrixes=False,
    )
    landmarker = vision.FaceLandmarker.create_from_options(options)

    img = Image.open(image_path).convert("RGB")
    image_w, image_h = img.size
    mp_image = mp.Image(image_format=mp.ImageFormat.SRGB, data=np.array(img))
    result = landmarker.detect(mp_image)
    if not result.face_landmarks:
        raise ValueError("No face detected in image")

    normalized = [(lm.x, lm.y) for lm in result.face_landmarks[0]]
    return extract_from_normalized_landmarks(normalized, float(image_w), float(image_h))


def extract_landmarks_from_image(
    image_path: str,
) -> Tuple[FaceMetrics, List[Tuple[float, float]], float, float]:
    """返回 metrics、归一化 landmark、图片宽高。"""
    try:
        import mediapipe as mp
        from mediapipe.tasks import python as mp_python
        from mediapipe.tasks.python import vision
        import numpy as np
        from PIL import Image
    except ImportError as e:
        raise RuntimeError(
            "mediapipe and Pillow required for image extraction. "
            "pip install mediapipe pillow numpy"
        ) from e

    model_candidates = [
        Path(__file__).parent.parent / "models" / "face_landmarker.task",
        Path(__file__).parent.parent.parent.parent.parent
        / "Documents"
        / "ios"
        / "huaga-scan3d"
        / "MediaPipe"
        / "face_landmarker.task",
    ]
    model_path = None
    for c in model_candidates:
        if c.exists():
            model_path = str(c)
            break
    if not model_path:
        raise FileNotFoundError(
            "face_landmarker.task not found. Place it in packages/face-core/models/"
        )

    base_options = mp_python.BaseOptions(model_asset_path=model_path)
    options = vision.FaceLandmarkerOptions(
        base_options=base_options,
        running_mode=vision.RunningMode.IMAGE,
        num_faces=1,
        min_face_detection_confidence=0.5,
        min_face_presence_confidence=0.5,
        min_tracking_confidence=0.5,
        output_face_blendshapes=False,
        output_facial_transformation_matrixes=False,
    )
    landmarker = vision.FaceLandmarker.create_from_options(options)

    img = Image.open(image_path).convert("RGB")
    image_w, image_h = img.size
    mp_image = mp.Image(image_format=mp.ImageFormat.SRGB, data=np.array(img))
    result = landmarker.detect(mp_image)
    if not result.face_landmarks:
        raise ValueError("No face detected in image")

    normalized = [(lm.x, lm.y) for lm in result.face_landmarks[0]]
    metrics = extract_from_normalized_landmarks(normalized, float(image_w), float(image_h))
    return metrics, normalized, float(image_w), float(image_h)
