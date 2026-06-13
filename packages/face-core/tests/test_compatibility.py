"""Golden-case tests using对照表四个组合特征."""

import pytest

from lixiang.classifier import classify_dimensions
from lixiang.compatibility import build_profile, compute_compatibility
from lixiang.extractor import FaceMetrics, extract_from_normalized_landmarks
from lixiang.landmarks import Point, augment_hairline


def _synthetic_landmarks(
    face_w: float = 200,
    face_h: float = 260,
    jaw_sharp: bool = False,
    round_face: bool = False,
) -> dict:
    """Build minimal synthetic landmark set for testing."""
    cx, cy = 150.0, 200.0
    hw = face_w / 2
    pts = {
        1: Point(cx, cy - 20),
        6: Point(cx - 5, cy - 40),
        94: Point(cx, cy + 10),
        13: Point(cx, cy + 25),
        17: Point(cx, cy + 35),
        61: Point(cx - 30, cy + 28),
        291: Point(cx + 30, cy + 28),
        152: Point(cx, cy + face_h / 2 - 30),
        107: Point(cx - 40, cy - 60),
        336: Point(cx + 40, cy - 60),
        46: Point(cx - 55, cy - 58),
        276: Point(cx + 55, cy - 58),
        133: Point(cx - 25, cy - 35),
        362: Point(cx + 25, cy - 35),
        33: Point(cx - 45, cy - 38),
        263: Point(cx + 45, cy - 38),
        10: Point(cx, cy - face_h / 2 + 20),
        151: Point(cx, cy - 70),
        31: Point(cx - 12, cy - 10),
        35: Point(cx + 12, cy - 10),
    }
    if round_face:
        pts[162] = Point(cx - hw * 0.85, cy - 80)
        pts[356] = Point(cx + hw * 0.85, cy - 80)
        pts[234] = Point(cx - hw * 0.82, cy - 20)
        pts[454] = Point(cx + hw * 0.82, cy - 20)
        pts[172] = Point(cx - hw * 0.78, cy + 60)
        pts[397] = Point(cx + hw * 0.78, cy + 60)
    elif jaw_sharp:
        pts[162] = Point(cx - hw * 0.7, cy - 80)
        pts[356] = Point(cx + hw * 0.7, cy - 80)
        pts[234] = Point(cx - hw * 0.95, cy - 20)
        pts[454] = Point(cx + hw * 0.95, cy - 20)
        pts[172] = Point(cx - hw * 0.95, cy + 80)
        pts[397] = Point(cx + hw * 0.95, cy + 80)
    else:
        pts[162] = Point(cx - hw * 0.75, cy - 80)
        pts[356] = Point(cx + hw * 0.75, cy - 80)
        pts[234] = Point(cx - hw * 0.88, cy - 20)
        pts[454] = Point(cx + hw * 0.88, cy - 20)
        pts[172] = Point(cx - hw * 0.82, cy + 70)
        pts[397] = Point(cx + hw * 0.82, cy + 70)
    pts[148] = Point(cx - 25, cy + face_h / 2 - 50)
    pts[377] = Point(cx + 25, cy + face_h / 2 - 50)
    augment_hairline(pts, 300.0, 400.0)
    return pts


def _metrics_from_synthetic(**kwargs) -> FaceMetrics:
    from lixiang.extractor import extract_from_landmarks

    pts = _synthetic_landmarks(**kwargs)
    return extract_from_landmarks(pts, 300.0, 400.0)


def test_yin_yang_complement_high():
    """组合二：圆润型 + 骨感型 → 阴阳咬合，互补分应较高."""
    ma = _metrics_from_synthetic(round_face=True)
    mb = _metrics_from_synthetic(jaw_sharp=True)
    pa = build_profile("a", ma)
    pb = build_profile("b", mb)
    result = compute_compatibility(pa, pb)
    assert result.complement_score > 50
    assert result.overall_score > 40
    assert result.archetype in ("yinYang", "kiteLine", "powerDuel")


def test_power_duel_archetype():
    """组合一：双方力量型."""
    # 较短面高 + 宽下颌 → 方脸/B 型，避免长脸判定为 C
    ma = _metrics_from_synthetic(jaw_sharp=True, face_h=200)
    mb = _metrics_from_synthetic(jaw_sharp=True, face_h=200)
    pa = build_profile("a", ma)
    pb = build_profile("b", mb)
    result = compute_compatibility(pa, pb)
    assert result.archetype == "powerDuel"


def test_twin_flame_high_resonance():
    """组合四：相似比例 → 高共振."""
    ma = _metrics_from_synthetic()
    mb = _metrics_from_synthetic()
    pa = build_profile("a", ma)
    pb = build_profile("b", mb)
    result = compute_compatibility(pa, pb)
    assert result.resonance_score > 90
    assert result.archetype == "twinFlame"


def test_classify_dimensions():
    m = _metrics_from_synthetic(round_face=True)
    dims = classify_dimensions(m)
    assert dims.face_shape in ("A", "B", "C")
    assert dims.brow_eye in ("strongBrow_softEye", "softBrow_sharpEye", "bothSoft")
