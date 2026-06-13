"""CompatibilityEngine — complement, resonance, anchor matching."""

from __future__ import annotations

import math
from dataclasses import dataclass, field
from typing import Any, Dict, List, Optional, Tuple

from .classifier import FaceDimensions, classify_dimensions
from .extractor import FaceMetrics, THRESHOLDS


@dataclass
class FaceProfile:
    user_id: str
    metrics: FaceMetrics
    dimensions: FaceDimensions
    source: str = "photo"
    landmark_version: str = "mediapipe478"

    def to_dict(self) -> dict:
        return {
            "userId": self.user_id,
            "source": self.source,
            "landmarkVersion": self.landmark_version,
            "metrics": {
                "faceRatio": self.metrics.face_ratio,
                "jawAngle": self.metrics.jaw_angle,
                "courtRatios": self.metrics.court_ratios,
                "eyeSegmentRatios": self.metrics.eye_segment_ratios,
                "templeCheekJaw": self.metrics.temple_cheek_jaw,
                "browSlope": self.metrics.brow_slope,
                "eyeTiltLeft": self.metrics.eye_tilt_left,
                "eyeTiltRight": self.metrics.eye_tilt_right,
                "eyeWidthRatio": self.metrics.eye_width_ratio,
                "noseProminence": self.metrics.nose_prominence,
                "noseRoundness": self.metrics.nose_roundness,
                "philtrumRatio": self.metrics.philtrum_ratio,
                "lipThicknessRatio": self.metrics.lip_thickness_ratio,
                "mouthCornerTilt": self.metrics.mouth_corner_tilt,
                "chinNarrowRatio": self.metrics.chin_narrow_ratio,
                "innerEyeDistanceRatio": self.metrics.inner_eye_distance_ratio,
                "browEyeDistanceRatio": self.metrics.brow_eye_distance_ratio,
                "activeTraits": self.metrics.active_traits,
            },
            "dimensions": self.dimensions.to_dict(),
            "faceShapeName": self.metrics.face_shape_name,
        }


@dataclass
class CompatibilityReport:
    chemistry: str = ""
    energy_flow: str = ""
    golden_moments: str = ""
    storm_moments: str = ""
    advice: str = ""


@dataclass
class CompatibilityResult:
    overall_score: float
    complement_score: float
    resonance_score: float
    anchor_score: float
    archetype: str
    report: CompatibilityReport = field(default_factory=CompatibilityReport)

    def to_dict(self) -> dict:
        return {
            "overallScore": round(self.overall_score, 1),
            "complementScore": round(self.complement_score, 1),
            "resonanceScore": round(self.resonance_score, 1),
            "anchorScore": round(self.anchor_score, 1),
            "archetype": self.archetype,
            "report": {
                "chemistry": self.report.chemistry,
                "energyFlow": self.report.energy_flow,
                "goldenMoments": self.report.golden_moments,
                "stormMoments": self.report.storm_moments,
                "advice": self.report.advice,
            },
        }


FACE_SHAPE_COMPLEMENT = {
    ("A", "B"): 1.0,
    ("A", "C"): 0.9,
    ("B", "C"): 0.85,
    ("A", "A"): 0.3,
    ("B", "B"): 0.4,
    ("C", "C"): 0.35,
}

BROW_EYE_COMPLEMENT = {
    ("strongBrow_softEye", "softBrow_sharpEye"): 1.0,
    ("strongBrow_softEye", "bothSoft"): 0.6,
    ("softBrow_sharpEye", "bothSoft"): 0.65,
    ("bothSoft", "bothSoft"): 0.4,
}

LIP_CHIN_COMPLEMENT = {
    ("lipStrong", "chinStrong"): 1.0,
    ("lipStrong", "balanced"): 0.55,
    ("chinStrong", "balanced"): 0.55,
    ("balanced", "balanced"): 0.45,
}


def _pair_score(table: dict, a: str, b: str, default: float = 0.5) -> float:
    return table.get((a, b), table.get((b, a), default))


def cosine_similarity(v1: List[float], v2: List[float]) -> float:
    if len(v1) != len(v2) or not v1:
        return 0.0
    dot = sum(a * b for a, b in zip(v1, v2))
    mag1 = math.sqrt(sum(a * a for a in v1))
    mag2 = math.sqrt(sum(b * b for b in v2))
    if mag1 < 1e-9 or mag2 < 1e-9:
        return 0.0
    return max(0.0, min(1.0, dot / (mag1 * mag2)))


def complement_score(da: FaceDimensions, db: FaceDimensions) -> float:
    scores = [
        _pair_score(FACE_SHAPE_COMPLEMENT, da.face_shape, db.face_shape),
        _pair_score(BROW_EYE_COMPLEMENT, da.brow_eye, db.brow_eye),
        _pair_score(LIP_CHIN_COMPLEMENT, da.lip_chin, db.lip_chin),
    ]
    return sum(scores) / len(scores) * 100


def resonance_score(ma: FaceMetrics, mb: FaceMetrics) -> float:
    va, vb = ma.to_vector(), mb.to_vector()
    return cosine_similarity(va, vb) * 100


def anchor_score(da: FaceDimensions, db: FaceDimensions) -> float:
    matches = 0
    total = 4
    if da.face_shape == db.face_shape:
        matches += 1
    if da.nose_ear == db.nose_ear:
        matches += 1
    if da.lip_chin == db.lip_chin:
        matches += 1
    if da.brow_eye == db.brow_eye:
        matches += 1
    return matches / total * 100


def detect_archetype(
    da: FaceDimensions,
    db: FaceDimensions,
    ma: FaceMetrics,
    mb: FaceMetrics,
    resonance: float,
) -> str:
    if da.face_shape == "B" and db.face_shape == "B":
        return "powerDuel"
    if resonance > 80 and da.face_shape == db.face_shape:
        return "twinFlame"
    shapes = {da.face_shape, db.face_shape}
    if "A" in shapes and ("B" in shapes or "C" in shapes):
        return "yinYang"
    eye_up_a = ma.eye_tilt_left < -1 or ma.eye_tilt_right < -1
    eye_up_b = mb.eye_tilt_left < -1 or mb.eye_tilt_right < -1
    jaw_round_a = ma.jaw_angle > THRESHOLDS["jaw_angle_round_min"]
    jaw_round_b = mb.jaw_angle > THRESHOLDS["jaw_angle_round_min"]
    if (eye_up_a and jaw_round_b) or (eye_up_b and jaw_round_a):
        return "kiteLine"
    if resonance > 65:
        return "twinFlame"
    if complement_score(da, db) > 70:
        return "yinYang"
    return "yinYang"


ARCHETYPE_LABELS = {
    "powerDuel": "强强博弈型",
    "yinYang": "阴阳咬合型",
    "kiteLine": "风筝与线型",
    "twinFlame": "双生火焰型",
}


def build_report(
    archetype: str,
    da: FaceDimensions,
    db: FaceDimensions,
    ma: FaceMetrics,
    mb: FaceMetrics,
    templates: Optional[Dict[str, Any]] = None,
) -> CompatibilityReport:
    label = ARCHETYPE_LABELS.get(archetype, "阴阳咬合型")
    shape_a = ma.face_shape_name
    shape_b = mb.face_shape_name

    if archetype == "powerDuel":
        return CompatibilityReport(
            chemistry=f"{label}：双方骨量感重，{shape_a} 配 {shape_b}，是独立王国的结盟。",
            energy_flow="双方输出【执行力、领地意识】，互相欣赏对方的狠劲。",
            golden_moments="目标一致时无坚不摧，能在高压环境下成为彼此最坚实的后盾。",
            storm_moments="理念不合时演变成尊严拉锯战，双方欠缺柔软共情，情感易在硬碰硬中消耗。",
            advice="划疆而治：在生活、事业、财务等领域明确总司令与参谋长角色。",
        )
    if archetype == "yinYang":
        return CompatibilityReport(
            chemistry=f"{label}：{shape_a} 的情感供给与 {shape_b} 的理智分析形成能量互补。",
            energy_flow=f"{shape_a} 方输出【热度、黏性】→ {shape_b} 方；{shape_b} 方输出【骨架、方向】→ {shape_a} 方。",
            golden_moments="一方给予无条件包容，另一方在这种包容中获得难得的松弛感。",
            storm_moments="追与逃模式：情感需求错位，一方加倍付出，另一方选择后退。",
            advice="翻译爱的语言：冷静不是不爱；一句简短肯定、一个主动拥抱，效能远胜十个逻辑方案。",
        )
    if archetype == "kiteLine":
        return CompatibilityReport(
            chemistry=f"{label}：冒险家与定心丸的动态平衡。",
            energy_flow="一方提供情绪容器与兜底安全感，另一方注入活力与色彩。",
            golden_moments="有前进的冲劲，有兜底的安全感，突破舒适区与生活稳定并存。",
            storm_moments="情绪容器满溢风险：一方将挫折随意倾倒，另一方长期单方面承载。",
            advice="建立情绪排污系统：明确伴侣不是情绪垃圾桶；定心丸也需表达「我现在也需要被照顾」。",
        )
    return CompatibilityReport(
        chemistry=f"{label}：{shape_a} 与 {shape_b} 神韵比例高度一致，沟通成本极低。",
        energy_flow="爱对方如同爱自己，极致熟悉感带来无与伦比的安全感。",
        golden_moments="热恋期极短就能进入深度理解，一个眼神就能传情达意。",
        storm_moments="缺陷共振：双方缺点相似，缺乏互补力量来平衡，关系可能缺乏成长张力。",
        advice="引入外部视角：建立异质性人际网络，刻意制造挑战和新鲜感。",
    )


def compute_compatibility(profile_a: FaceProfile, profile_b: FaceProfile) -> CompatibilityResult:
    w = THRESHOLDS["compatibility_weights"]
    comp = complement_score(profile_a.dimensions, profile_b.dimensions)
    res = resonance_score(profile_a.metrics, profile_b.metrics)
    anc = anchor_score(profile_a.dimensions, profile_b.dimensions)
    overall = comp * w["complement"] + res * w["resonance"] + anc * w["anchor"]
    archetype = detect_archetype(
        profile_a.dimensions,
        profile_b.dimensions,
        profile_a.metrics,
        profile_b.metrics,
        res,
    )
    report = build_report(
        archetype,
        profile_a.dimensions,
        profile_b.dimensions,
        profile_a.metrics,
        profile_b.metrics,
    )
    return CompatibilityResult(
        overall_score=overall,
        complement_score=comp,
        resonance_score=res,
        anchor_score=anc,
        archetype=archetype,
        report=report,
    )


def build_profile(user_id: str, metrics: FaceMetrics, source: str = "photo") -> FaceProfile:
    return FaceProfile(
        user_id=user_id,
        metrics=metrics,
        dimensions=classify_dimensions(metrics),
        source=source,
    )
