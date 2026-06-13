"""标注点位单元测试 — 对齐面相学方案各部位。"""

import math

from lixiang.annotations import (
    FACE_OVAL_INDICES,
    PHYSIOGNOMY_FRONT_REGIONS,
    build_annotation_payload,
    build_front_annotations,
)
from lixiang.demo_landmarks import build_demo_landmarks


def test_front_regions_cover_physiognomy_parts():
    labels = {r["label"] for r in PHYSIOGNOMY_FRONT_REGIONS}
    required = {"天庭", "印堂", "左太阳穴", "右太阳穴", "左颧骨", "右颧骨",
                "左苹果肌", "右苹果肌", "左法令纹", "右法令纹", "鼻基底",
                "左下颌角", "右下颌角", "地阁", "面部轮廓"}
    assert required.issubset(labels)


def test_hairline_normalized_not_divide_by_image_h():
    landmarks = build_demo_landmarks("front")
    regions = build_front_annotations(landmarks)
    upper = next(r for r in regions if r["id"] == "upper_court")
    hairline = next(p for p in upper["points"] if p.get("index") == 10000)
    p10 = landmarks[10]
    assert hairline["y"] < p10[1]
    assert 0.0 <= hairline["y"] <= 1.0


def test_face_contour_polyline_closed():
    landmarks = build_demo_landmarks("front")
    payload = build_annotation_payload(landmarks, 640, 480, pose="front")
    contour = next(r for r in payload["front"] if r["id"] == "face_contour")
    assert contour["draw"] == "polyline"
    assert len(contour["points"]) == len(FACE_OVAL_INDICES) + 1
    first, last = contour["points"][0], contour["points"][-1]
    assert first["x"] == last["x"] and first["y"] == last["y"]


def test_centroid_present():
    landmarks = build_demo_landmarks("front")
    regions = build_front_annotations(landmarks)
    for region in regions:
        assert region.get("centroid") is not None
        c = region["centroid"]
        assert 0.0 <= c["x"] <= 1.0
        assert 0.0 <= c["y"] <= 1.0


def test_side_pose_profile_regions():
    landmarks = build_demo_landmarks("side")
    payload = build_annotation_payload(landmarks, 1.0, 1.0, pose="side")
    profile_labels = {r["label"] for r in payload["profile"]}
    assert "鼻梁" in profile_labels
    assert "下颌角" in profile_labels
