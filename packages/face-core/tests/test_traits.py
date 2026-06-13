"""Tests for 34-trait catalog."""

from lixiang.extractor import FaceMetrics
from lixiang.traits import TRAIT_CATALOG, detect_trait_ids, detect_traits_with_ids, personality_summary


def test_catalog_has_34_traits():
    assert len(TRAIT_CATALOG) == 34
    ids = [t.id for t in TRAIT_CATALOG]
    assert ids == list(range(1, 35))


def test_detect_traits_returns_ids_and_names():
    metrics = FaceMetrics(
        face_ratio=1.0,
        jaw_angle=130.0,
        court_ratios=[0.36, 0.32, 0.32],
        eye_segment_ratios=[0.2, 0.2, 0.2, 0.2, 0.2],
        temple_cheek_jaw=[0.9, 1.0, 0.85],
        brow_slope=-0.02,
        eye_tilt_left=-1.0,
        eye_tilt_right=-1.0,
        eye_width_ratio=0.28,
        nose_prominence=0.12,
        nose_roundness=0.6,
        philtrum_ratio=0.08,
        lip_thickness_ratio=0.045,
        mouth_corner_tilt=0.5,
        chin_narrow_ratio=0.7,
        face_shape_name="圆脸",
    )
    trait_ids = detect_trait_ids(metrics)
    assert all(1 <= tid <= 34 for tid in trait_ids)
    items = detect_traits_with_ids(metrics)
    assert all("id" in x and "name" in x for x in items)
    assert len(items) == len(trait_ids)


def test_personality_summary_non_empty():
    metrics = FaceMetrics(face_shape_name="鹅蛋脸", jaw_angle=140.0, face_ratio=1.15)
    summary = personality_summary(metrics)
    assert isinstance(summary, str)
    assert len(summary) > 0
