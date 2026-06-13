"""34 项面相特征目录 — 对齐《面相适配度对照表》量化规则表。"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Callable, Dict, List, Optional

from .extractor import FaceMetrics, THRESHOLDS


@dataclass(frozen=True)
class TraitDefinition:
    id: int
    name: str
    measurable: bool = True
    note: str = ""


TRAIT_CATALOG: List[TraitDefinition] = [
    TraitDefinition(1, "面宽≈面长"),
    TraitDefinition(2, "下颌圆润"),
    TraitDefinition(3, "下颌角明显"),
    TraitDefinition(4, "面长明显大于面宽"),
    TraitDefinition(5, "额宽下窄"),
    TraitDefinition(6, "颧骨最宽"),
    TraitDefinition(7, "天庭长"),
    TraitDefinition(8, "人庭长"),
    TraitDefinition(9, "地格长"),
    TraitDefinition(10, "额部宽阔"),
    TraitDefinition(11, "额部较窄"),
    TraitDefinition(12, "前额突出圆润", note="需侧脸/3D，2D 近似略过"),
    TraitDefinition(13, "眉形平直"),
    TraitDefinition(14, "眉尾上扬"),
    TraitDefinition(15, "眉尾下垂"),
    TraitDefinition(16, "眼裂较长"),
    TraitDefinition(17, "眼裂较短"),
    TraitDefinition(18, "外眼角高于内眼角"),
    TraitDefinition(19, "外眼角低于内眼角"),
    TraitDefinition(20, "鼻梁突出"),
    TraitDefinition(21, "鼻梁较平"),
    TraitDefinition(22, "鼻尖圆润"),
    TraitDefinition(23, "鼻尖收窄"),
    TraitDefinition(24, "人中长且凹陷明显"),
    TraitDefinition(25, "人中长度较短"),
    TraitDefinition(26, "唇体饱满"),
    TraitDefinition(27, "唇厚较薄"),
    TraitDefinition(28, "嘴角高于水平线"),
    TraitDefinition(29, "嘴角低于水平线"),
    TraitDefinition(30, "下颌圆润(辅)"),
    TraitDefinition(31, "下颌宽大"),
    TraitDefinition(32, "下巴收窄"),
    TraitDefinition(33, "耳长较长", measurable=False, note="正脸图无耳点"),
    TraitDefinition(34, "耳垂明显", measurable=False, note="正脸图无耳点"),
]

TRAIT_NAME_BY_ID: Dict[int, str] = {t.id: t.name for t in TRAIT_CATALOG}


def _evaluators(metrics: FaceMetrics) -> Dict[int, bool]:
    t = THRESHOLDS
    tc = metrics.temple_cheek_jaw
    forehead_ratio = tc[0] if tc else 1.0
    jaw_ratio = tc[2] if len(tc) > 2 else 1.0

    return {
        1: t["face_ratio_square_min"] <= metrics.face_ratio <= t["face_ratio_square_max"],
        2: metrics.jaw_angle > t["jaw_angle_round_min"],
        3: metrics.jaw_angle < t["jaw_angle_sharp_max"],
        4: metrics.face_ratio >= t["face_ratio_long_min"],
        5: jaw_ratio <= t.get("forehead_narrow_ratio_max", 0.85) and forehead_ratio < 1.0,
        6: metrics.face_width > 0 and tc[1] >= max(tc[0], tc[2]) if len(tc) >= 3 else False,
        7: len(metrics.court_ratios) > 0 and metrics.court_ratios[0] > t["upper_court_ratio_min"],
        8: len(metrics.court_ratios) > 1 and metrics.court_ratios[1] > t["middle_court_ratio_min"],
        9: len(metrics.court_ratios) > 2 and metrics.court_ratios[2] > t["lower_court_ratio_min"],
        10: forehead_ratio >= t.get("forehead_wide_ratio_min", 0.8),
        11: forehead_ratio <= t.get("forehead_narrow_width_ratio_max", 0.65),
        12: False,
        13: abs(metrics.brow_slope) < t["brow_flat_slope_max"],
        14: metrics.brow_slope < t["brow_up_slope_max"],
        15: metrics.brow_slope > t["brow_down_slope_min"],
        16: metrics.eye_width_ratio > t["eye_width_long_ratio_min"],
        17: metrics.eye_width_ratio < t["eye_width_short_ratio_max"],
        18: metrics.eye_tilt_left < 0 or metrics.eye_tilt_right < 0,
        19: metrics.eye_tilt_left > 1 or metrics.eye_tilt_right > 1,
        20: metrics.nose_prominence > t["nose_prominent_ratio_min"],
        21: metrics.nose_prominence < t["nose_flat_ratio_max"],
        22: metrics.nose_roundness > 0 and metrics.nose_roundness <= t.get("nose_round_height_width_max", 0.8),
        23: metrics.nose_roundness > t.get("nose_round_height_width_max", 0.8),
        24: metrics.philtrum_ratio > t["philtrum_long_ratio_min"],
        25: metrics.philtrum_ratio < t["philtrum_short_ratio_max"],
        26: metrics.lip_thickness_ratio > t["lip_full_ratio_min"],
        27: metrics.lip_thickness_ratio < t["lip_thin_ratio_max"],
        28: metrics.mouth_corner_tilt > 0,
        29: metrics.mouth_corner_tilt < 0,
        30: metrics.jaw_angle > t["jaw_angle_round_min"],
        31: jaw_ratio > t["jaw_wide_ratio_min"],
        32: metrics.chin_narrow_ratio <= t["chin_narrow_ratio_max"],
        33: False,
        34: False,
    }


def detect_trait_ids(metrics: FaceMetrics) -> List[int]:
    ev = _evaluators(metrics)
    return [tid for tid, ok in ev.items() if ok]


def detect_traits_with_ids(metrics: FaceMetrics) -> List[dict]:
    ev = _evaluators(metrics)
    out: List[dict] = []
    for trait in TRAIT_CATALOG:
        if not trait.measurable:
            continue
        if ev.get(trait.id):
            out.append({"id": trait.id, "name": trait.name})
    return out


def personality_summary(metrics: FaceMetrics) -> str:
    """基于维度与特征生成娱乐向性格摘要。"""
    from .classifier import classify_dimensions

    dims = classify_dimensions(metrics)
    parts: List[str] = []
    shape_text = {
        "A": "亲和力高、重情感，善于营造温暖氛围。",
        "B": "决断力强、重规则，执行力与领地意识突出。",
        "C": "思维敏捷、善沟通，理想主义与敏感并存。",
    }
    parts.append(shape_text.get(dims.face_shape, ""))
    if dims.brow_eye == "strongBrow_softEye":
        parts.append("外在有原则，内在温和，典型的护短型。")
    elif dims.brow_eye == "softBrow_sharpEye":
        parts.append("外在随和，内在目标感强。")
    if dims.nose_ear == "noseStrong":
        parts.append("自我驱动力强，事业心明显。")
    if dims.lip_chin == "lipStrong":
        parts.append("表达欲强，重视生活体验。")
    elif dims.lip_chin == "chinStrong":
        parts.append("意志力突出，情感表达相对克制。")
    return " ".join(p for p in parts if p)
