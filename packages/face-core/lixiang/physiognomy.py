"""传统相学诗意命名 — 鹰钩鼻、柳叶眉等，含性格与适配建议。"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Dict, List, Optional, Tuple

from .extractor import FaceMetrics, THRESHOLDS
from .traits import detect_trait_ids


@dataclass(frozen=True)
class PoeticFeature:
    key: str
    name: str
    category: str
    personality: str
    match_with: Tuple[str, ...]
    match_reason: str


# 鼻型互补逻辑（基于方案「阴阳咬合」：锐利主谋 ↔ 圆润包容）
# 鹰钩鼻首选悬胆鼻（贵相圆润），次选塌鼻（随和承接）；蒜头鼻可用但双「执」需沟通
NOSE_MATCH_REASONS: Dict[str, Dict[str, str]] = {
    "鹰钩鼻": {
        "悬胆鼻": "悬胆主财禄厚道、鼻头圆润，最能中和鹰钩的锐利与多疑，典型「主谋+稳盘」。",
        "塌鼻": "塌鼻随和不争锋，可承接鹰钩的压力与算计，关系节奏更松弛。",
        "蒜头鼻": "蒜头宽厚圆润也能化锐气，但双方皆偏固执，宜明确分工、少在细节上较劲。",
    },
    "悬胆鼻": {
        "鹰钩鼻": "鹰钩善谋、悬胆厚德，事业家庭易形成策动与守成的分工。",
        "剑眉": "立体眉鼻增决断，与悬胆的稳形成内外互补。",
    },
    "蒜头鼻": {
        "直鼻": "直鼻讲原则、蒜头重人情，可形成规矩与圆融的搭配。",
        "鹰钩鼻": "鹰钩出谋略、蒜头稳根基，互补但需避免双方都太执拗。",
    },
}

POETIC_CATALOG: List[PoeticFeature] = [
    PoeticFeature(
        "hook_nose", "鹰钩鼻", "鼻",
        "心思缜密、观察力强，做事有韧劲，偶尔显得多疑或计较细节。",
        ("悬胆鼻", "塌鼻", "蒜头鼻"),
        "宜配圆润厚道的鼻型，一方策动一方包容，事业与家庭易互补。",
    ),
    PoeticFeature(
        "dan_dan_nose", "悬胆鼻", "鼻",
        "鼻头圆润下垂、有肉，财禄厚实，心性端正，做事有底、重信守诺。",
        ("鹰钩鼻", "剑眉"),
        "与谋略型鼻眉相配，刚柔互济，易形成策动与守成的分工。",
    ),
    PoeticFeature(
        "garlic_nose", "蒜头鼻", "鼻",
        "厚道务实、重义气，财运与人缘较旺，有时略显固执。",
        ("直鼻", "鹰钩鼻"),
        "直鼻主原则、蒜头主人情；与鹰钩搭配可互补，但宜避免双方都太执拗。",
    ),
    PoeticFeature(
        "straight_nose", "直鼻", "鼻",
        "正直坦率、原则感强，做事有条理，是可靠的执行者。",
        ("柳叶眉", "弯眉"),
        "与柔和眉型相配，刚柔并济，沟通顺畅。",
    ),
    PoeticFeature(
        "flat_nose", "塌鼻", "鼻",
        "随和低调、不喜争锋，重感受与氛围，适合协作型角色。",
        ("剑眉", "悬胆鼻"),
        "配立体眉鼻可增强气场与决断力。",
    ),
    PoeticFeature(
        "willow_brow", "柳叶眉", "眉",
        "细腻敏感、审美出众，善解人意，情感丰富。",
        ("剑眉", "鹰钩鼻"),
        "与棱角分明的眉鼻形成阴阳互补，一动一静。",
    ),
    PoeticFeature(
        "straight_brow", "一字眉", "眉",
        "意志坚定、讲原则，做事干脆，有领导气场。",
        ("弯眉", "桃花眼"),
        "配柔和眉眼可缓和中正，关系更温润。",
    ),
    PoeticFeature(
        "sword_brow", "剑眉", "眉",
        "果敢刚毅、行动力强，护短且重义气。",
        ("柳叶眉", "塌鼻"),
        "与柔和特征搭配，避免双方都过于强势。",
    ),
    PoeticFeature(
        "arch_brow", "弯眉", "眉",
        "温和包容、善于倾听，重视和谐与长期关系。",
        ("剑眉", "直鼻"),
        "与棱角型相配，一方定方向一方稳情绪。",
    ),
    PoeticFeature(
        "phoenix_eye", "丹凤眼", "眼",
        "眼光长远、气质清冷，有主见，审美与品味突出。",
        ("桃花眼", "圆脸"),
        "与温润脸型或含情眼型平衡疏离感。",
    ),
    PoeticFeature(
        "peach_eye", "桃花眼", "眼",
        "亲和力强、感染力佳，善于表达情感。",
        ("丹凤眼", "方脸"),
        "与清冷或力量型面相形成吸引力反差。",
    ),
    PoeticFeature(
        "full_lip", "厚唇", "唇",
        "热情外向、享受生活，表达欲与感官体验需求高。",
        ("薄唇", "下巴宽厚"),
        "与克制型唇颏搭配，生活节奏易调和。",
    ),
    PoeticFeature(
        "thin_lip", "薄唇", "唇",
        "理性克制、重承诺，情感表达含蓄但持久。",
        ("厚唇", "鹅蛋脸"),
        "与热情型唇形互补，一方点火一方稳盘。",
    ),
    PoeticFeature(
        "round_face", "圆脸", "脸型",
        "亲和包容、人缘好，重感情与安全感。",
        ("长脸", "心形脸"),
        "与修长或棱角脸型形成能量互补。",
    ),
    PoeticFeature(
        "square_face", "方脸", "脸型",
        "稳重可靠、执行力强，有原则与边界感。",
        ("圆脸", "柳叶眉"),
        "圆润柔和型可软化棱角，相处更轻松。",
    ),
]

POETIC_BY_NAME: Dict[str, PoeticFeature] = {p.name: p for p in POETIC_CATALOG}


def _has_traits(metrics: FaceMetrics, *ids: int) -> bool:
    active = set(detect_trait_ids(metrics))
    return any(tid in active for tid in ids)


def detect_poetic_features(metrics: FaceMetrics) -> List[dict]:
    """从几何特征推断诗意面相类型。"""
    t = THRESHOLDS
    found: List[PoeticFeature] = []

    # 鼻型 — 互斥判定：尖挺→鹰钩，挺圆→悬胆，宽圆→蒜头，平→塌，挺直→直鼻
    round_max = t.get("nose_round_height_width_max", 0.8)
    if _has_traits(metrics, 21):
        found.append(POETIC_BY_NAME["塌鼻"])
    elif (
        _has_traits(metrics, 20)
        and _has_traits(metrics, 23)
        and metrics.nose_prominence > t["nose_prominent_ratio_min"] * 1.1
    ):
        found.append(POETIC_BY_NAME["鹰钩鼻"])
    elif _has_traits(metrics, 20) and _has_traits(metrics, 22):
        found.append(POETIC_BY_NAME["悬胆鼻"])
    elif _has_traits(metrics, 22):
        found.append(POETIC_BY_NAME["蒜头鼻"])
    elif _has_traits(metrics, 20) or metrics.nose_prominence > t["nose_prominent_ratio_min"]:
        found.append(POETIC_BY_NAME["直鼻"])

    # 眉型
    if _has_traits(metrics, 14):
        found.append(POETIC_BY_NAME["柳叶眉"])
    elif _has_traits(metrics, 13):
        found.append(POETIC_BY_NAME["一字眉"])
    elif _has_traits(metrics, 15):
        found.append(POETIC_BY_NAME["弯眉"])
    elif abs(metrics.brow_slope) > t["brow_flat_slope_max"] * 1.5:
        found.append(POETIC_BY_NAME["剑眉"])

    # 眼型
    if _has_traits(metrics, 18) and metrics.eye_width_ratio > t["eye_width_long_ratio_min"]:
        found.append(POETIC_BY_NAME["丹凤眼"])
    elif _has_traits(metrics, 16) and (_has_traits(metrics, 28) or metrics.mouth_corner_tilt > 0):
        found.append(POETIC_BY_NAME["桃花眼"])

    # 唇型
    if _has_traits(metrics, 26):
        found.append(POETIC_BY_NAME["厚唇"])
    elif _has_traits(metrics, 27):
        found.append(POETIC_BY_NAME["薄唇"])

    # 脸型
    shape = metrics.face_shape_name
    if shape in ("圆脸", "鹅蛋脸"):
        found.append(POETIC_BY_NAME["圆脸"])
    elif shape == "方脸":
        found.append(POETIC_BY_NAME["方脸"])

    # 去重保序
    seen: set[str] = set()
    unique: List[PoeticFeature] = []
    for item in found:
        if item.key not in seen:
            seen.add(item.key)
            unique.append(item)

    return [
        {
            "key": p.key,
            "name": p.name,
            "category": p.category,
            "personality": p.personality,
            "matchWith": list(p.match_with),
            "matchReason": p.match_reason,
        }
        for p in unique
    ]


def build_match_suggestions(
    self_features: List[dict],
    partner_features: Optional[List[dict]] = None,
) -> List[dict]:
    """生成适配对象建议。"""
    suggestions: List[dict] = []
    self_names = {f["name"] for f in self_features}

    for feat in self_features:
        self_name = feat["name"]
        match_list = feat.get("matchWith", [])
        for rank, target in enumerate(match_list):
            reason = (
                NOSE_MATCH_REASONS.get(self_name, {}).get(target)
                or feat.get("matchReason", "")
            )
            base_score = 90 - rank * 6
            if partner_features:
                partner_names = {f["name"] for f in partner_features}
                if target in partner_names:
                    suggestions.append({
                        "type": "matched",
                        "selfFeature": self_name,
                        "partnerFeature": target,
                        "title": f"{self_name} × {target}",
                        "reason": reason,
                        "score": base_score + 2,
                    })
                continue
            if target not in self_names:
                suggestions.append({
                    "type": "ideal",
                    "selfFeature": self_name,
                    "partnerFeature": target,
                    "title": f"宜配 {target}",
                    "reason": reason,
                    "score": base_score,
                })

    if partner_features and not suggestions:
        suggestions.append({
            "type": "general",
            "title": "特征组合有别",
            "reason": "双方鼻眉唇型差异明显，宜以沟通节奏互补，避免在细节上较劲。",
            "score": 62,
        })

    return suggestions[:6]
