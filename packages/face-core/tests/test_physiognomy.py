from lixiang.extractor import FaceMetrics
from lixiang.physiognomy import (
    build_match_suggestions,
    detect_poetic_features,
)


def _metrics(**kwargs) -> FaceMetrics:
    base = dict(
        face_ratio=1.0,
        jaw_angle=140,
        brow_slope=-0.02,
        eye_width_ratio=0.14,
        nose_prominence=0.05,
        nose_roundness=0.6,
        lip_thickness_ratio=0.03,
        face_shape_name="鹅蛋脸",
        active_traits=[],
    )
    base.update(kwargs)
    m = FaceMetrics(**{k: v for k, v in base.items() if k != "active_traits"})
    m.active_traits = base["active_traits"]
    return m


def test_detect_hook_nose_sharp_tip():
    metrics = _metrics(
        nose_prominence=0.07,
        nose_roundness=1.1,
        active_traits=["鼻梁突出", "鼻尖收窄"],
    )
    names = {f["name"] for f in detect_poetic_features(metrics)}
    assert "鹰钩鼻" in names
    assert "蒜头鼻" not in names


def test_detect_dan_dan_nose_prominent_round():
    metrics = _metrics(
        nose_prominence=0.06,
        nose_roundness=0.65,
        active_traits=["鼻梁突出", "鼻尖圆润"],
    )
    names = {f["name"] for f in detect_poetic_features(metrics)}
    assert "悬胆鼻" in names
    assert "鹰钩鼻" not in names


def test_detect_garlic_nose_round_without_prominent_bridge():
    metrics = _metrics(
        nose_prominence=0.03,
        nose_roundness=0.55,
        active_traits=["鼻尖圆润"],
    )
    names = {f["name"] for f in detect_poetic_features(metrics)}
    assert "蒜头鼻" in names
    assert "悬胆鼻" not in names


def test_hook_nose_prefers_dan_dan_match():
    hook = next(
        f for f in detect_poetic_features(_metrics(
            nose_prominence=0.07,
            nose_roundness=1.1,
            active_traits=["鼻梁突出", "鼻尖收窄"],
        ))
        if f["name"] == "鹰钩鼻"
    )
    assert hook["matchWith"][0] == "悬胆鼻"
    assert "蒜头鼻" in hook["matchWith"]

    suggestions = build_match_suggestions([hook])
    assert suggestions[0]["partnerFeature"] == "悬胆鼻"
    assert "稳盘" in suggestions[0]["reason"] or "厚道" in suggestions[0]["reason"]


def test_cross_match_hook_and_dan_dan():
    hook_metrics = _metrics(
        nose_prominence=0.07,
        nose_roundness=1.1,
        active_traits=["鼻梁突出", "鼻尖收窄"],
    )
    dan_metrics = _metrics(
        nose_prominence=0.06,
        nose_roundness=0.65,
        active_traits=["鼻梁突出", "鼻尖圆润"],
    )
    self_f = detect_poetic_features(hook_metrics)
    partner_f = detect_poetic_features(dan_metrics)
    matched = build_match_suggestions(self_f, partner_f)
    assert any(s["partnerFeature"] == "悬胆鼻" for s in matched)
