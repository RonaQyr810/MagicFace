"""人脸标注点位 — 对齐《面相学与ai标注方案》各部位定义 + MediaPipe 478。"""

from __future__ import annotations

import math
from typing import Dict, List, Optional, Tuple

from .landmarks import INDICES

# MediaPipe Face Mesh 面部外轮廓（用于「面部轮廓」折线）
FACE_OVAL_INDICES = [
    10, 338, 297, 332, 284, 251, 389, 356, 454, 323, 361, 288,
    397, 365, 379, 378, 400, 377, 152, 148, 176, 149, 150, 136,
    172, 58, 132, 93, 234, 127, 162, 21, 54, 103, 67, 109,
]

# 正脸各部位 — 对应文档「各部位定义」+ 表2 关键点规范
PHYSIOGNOMY_FRONT_REGIONS: List[dict] = [
    {
        "id": "upper_court",
        "label": "天庭",
        "category": "三庭",
        "color": "#C9A8E8",
        "draw": "points",
        "indices": [10, 151, 10000],
    },
    {
        "id": "glabella",
        "label": "印堂",
        "category": "眉",
        "color": "#E879A8",
        "draw": "points",
        "indices": [9, 168],
    },
    {
        "id": "temple_left",
        "label": "左太阳穴",
        "category": "太阳穴",
        "color": "#DEB4FF",
        "draw": "points",
        "indices": [162, 127],
    },
    {
        "id": "temple_right",
        "label": "右太阳穴",
        "category": "太阳穴",
        "color": "#DEB4FF",
        "draw": "points",
        "indices": [356, 454],
    },
    {
        "id": "brow_left",
        "label": "左眉",
        "category": "眉",
        "color": "#F472B6",
        "draw": "polyline",
        "indices": [46, 55, 107, 66],
    },
    {
        "id": "brow_right",
        "label": "右眉",
        "category": "眉",
        "color": "#F472B6",
        "draw": "polyline",
        "indices": [276, 285, 336, 296],
    },
    {
        "id": "eye_left",
        "label": "左眼",
        "category": "眼",
        "color": "#60A5FA",
        "draw": "polyline",
        "indices": [33, 133, 159, 145, 160, 33],
    },
    {
        "id": "eye_right",
        "label": "右眼",
        "category": "眼",
        "color": "#60A5FA",
        "draw": "polyline",
        "indices": [263, 362, 386, 374, 385, 263],
    },
    {
        "id": "eye_gap",
        "label": "眼距",
        "category": "五眼",
        "color": "#93C5FD",
        "draw": "points",
        "indices": [133, 362],
    },
    {
        "id": "cheekbone_left",
        "label": "左颧骨",
        "category": "颧骨",
        "color": "#F59E0B",
        "draw": "points",
        "indices": [234, 123],
    },
    {
        "id": "cheekbone_right",
        "label": "右颧骨",
        "category": "颧骨",
        "color": "#F59E0B",
        "draw": "points",
        "indices": [454, 352],
    },
    {
        "id": "apple_cheek_left",
        "label": "左苹果肌",
        "category": "苹果肌",
        "color": "#FB7185",
        "draw": "points",
        "indices": [205, 50],
    },
    {
        "id": "apple_cheek_right",
        "label": "右苹果肌",
        "category": "苹果肌",
        "color": "#FB7185",
        "draw": "points",
        "indices": [425, 280],
    },
    {
        "id": "nasolabial_left",
        "label": "左法令纹",
        "category": "法令纹",
        "color": "#A78BFA",
        "draw": "polyline",
        "indices": [205, 50, 118],
    },
    {
        "id": "nasolabial_right",
        "label": "右法令纹",
        "category": "法令纹",
        "color": "#A78BFA",
        "draw": "polyline",
        "indices": [425, 280, 347],
    },
    {
        "id": "nose_bridge",
        "label": "山根",
        "category": "鼻",
        "color": "#FBBF24",
        "draw": "polyline",
        "indices": [6, 168, 197, 1],
    },
    {
        "id": "nose_wing",
        "label": "鼻翼",
        "category": "鼻",
        "color": "#F59E0B",
        "draw": "points",
        "indices": [31, 35, 48, 278],
    },
    {
        "id": "nose_base",
        "label": "鼻基底",
        "category": "鼻基底",
        "color": "#FCD34D",
        "draw": "points",
        "indices": [2, 94, 98, 327],
    },
    {
        "id": "philtrum",
        "label": "人中",
        "category": "人中",
        "color": "#FDA4AF",
        "draw": "polyline",
        "indices": [94, 13, 14],
    },
    {
        "id": "mouth",
        "label": "口唇",
        "category": "口",
        "color": "#F472B6",
        "draw": "polyline",
        "indices": [61, 78, 13, 14, 17, 308, 291, 61],
    },
    {
        "id": "jaw_angle_left",
        "label": "左下颌角",
        "category": "下颌角",
        "color": "#8C6B54",
        "draw": "points",
        "indices": [172, 136],
    },
    {
        "id": "jaw_angle_right",
        "label": "右下颌角",
        "category": "下颌角",
        "color": "#8C6B54",
        "draw": "points",
        "indices": [397, 365],
    },
    {
        "id": "chin",
        "label": "地阁",
        "category": "下巴",
        "color": "#78716C",
        "draw": "points",
        "indices": [152, 148, 377, 175],
    },
    {
        "id": "face_contour",
        "label": "面部轮廓",
        "category": "轮廓",
        "color": "rgba(201,168,232,0.85)",
        "draw": "polyline",
        "indices": FACE_OVAL_INDICES + [FACE_OVAL_INDICES[0]],
    },
]

# 侧面轮廓 — 文档要求正面/侧面双视图
PROFILE_SIDE_REGIONS: List[dict] = [
    {
        "id": "profile_forehead",
        "label": "额",
        "color": "#DEB4FF",
        "draw": "polyline",
        "indices": [10, 151, 10000],
    },
    {
        "id": "profile_brow",
        "label": "眉弓",
        "color": "#F472B6",
        "draw": "points",
        "indices": [107, 336],
    },
    {
        "id": "profile_nose",
        "label": "鼻梁",
        "color": "#F59E0B",
        "draw": "polyline",
        "indices": [168, 6, 197, 1, 4, 5, 94],
    },
    {
        "id": "profile_lip",
        "label": "唇颏",
        "color": "#F472B6",
        "draw": "polyline",
        "indices": [13, 14, 17, 152],
    },
    {
        "id": "profile_jaw",
        "label": "下颌角",
        "color": "#8C6B54",
        "draw": "polyline",
        "indices": [172, 152, 397],
    },
]

# 正脸图上的侧面推导线（鼻唇颏中线）
PROFILE_DERIVED_REGIONS: List[dict] = [
    {
        "id": "midline_forehead",
        "label": "额",
        "color": "#DEB4FF",
        "draw": "polyline",
        "indices": [10, 151, 10000],
    },
    {
        "id": "midline_nose",
        "label": "鼻",
        "color": "#F59E0B",
        "draw": "polyline",
        "indices": [6, 1, 94],
    },
    {
        "id": "midline_mouth",
        "label": "唇",
        "color": "#F472B6",
        "draw": "polyline",
        "indices": [13, 17],
    },
    {
        "id": "midline_chin",
        "label": "颏",
        "color": "#8C6B54",
        "draw": "polyline",
        "indices": [152, 172, 397],
    },
]


def _hairline_normalized(landmarks: List[Tuple[float, float]]) -> Optional[Dict[str, float]]:
    if len(landmarks) <= 151:
        return None
    p10, p151 = landmarks[10], landmarks[151]
    dist = math.hypot(p10[0] - p151[0], p10[1] - p151[1])
    return {
        "x": float(max(0.0, min(1.0, p10[0]))),
        "y": float(max(0.0, min(1.0, p10[1] - dist * 1.5))),
        "index": 10000,
    }


def _point_from_landmarks(
    landmarks: List[Tuple[float, float]],
    idx: int,
) -> Optional[Dict[str, float]]:
    if idx == 10000:
        return _hairline_normalized(landmarks)
    if idx >= len(landmarks):
        return None
    x, y = landmarks[idx]
    return {"x": float(x), "y": float(y), "index": idx}


def _region_centroid(points: List[dict]) -> Optional[Dict[str, float]]:
    if not points:
        return None
    xs = [p["x"] for p in points]
    ys = [p["y"] for p in points]
    return {"x": sum(xs) / len(xs), "y": sum(ys) / len(ys)}


def _build_regions(
    landmarks: List[Tuple[float, float]],
    spec: List[dict],
) -> List[dict]:
    regions: List[dict] = []
    for item in spec:
        points: List[dict] = []
        for idx in item["indices"]:
            pt = _point_from_landmarks(landmarks, idx)
            if pt:
                points.append(pt)
        if len(points) < 1:
            continue
        centroid = _region_centroid(points)
        regions.append({
            "id": item["id"],
            "label": item["label"],
            "category": item.get("category", ""),
            "color": item["color"],
            "draw": item.get("draw", "points"),
            "points": points,
            "centroid": centroid,
        })
    return regions


def build_front_annotations(
    landmarks: List[Tuple[float, float]],
    image_w: float = 1.0,
    image_h: float = 1.0,
) -> List[dict]:
    del image_w, image_h  # landmarks 已为归一化坐标
    return _build_regions(landmarks, PHYSIOGNOMY_FRONT_REGIONS)


def build_profile_annotations(
    landmarks: List[Tuple[float, float]],
    image_w: float = 1.0,
    image_h: float = 1.0,
    pose: str = "front",
) -> List[dict]:
    del image_w, image_h
    if pose == "side":
        return _build_regions(landmarks, PROFILE_SIDE_REGIONS)
    return _build_regions(landmarks, PROFILE_DERIVED_REGIONS)


def build_annotation_payload(
    landmarks: List[Tuple[float, float]],
    image_w: float,
    image_h: float,
    pose: str = "front",
) -> dict:
    return {
        "imageWidth": image_w,
        "imageHeight": image_h,
        "landmarkCount": len(landmarks),
        "pose": pose,
        "front": build_front_annotations(landmarks, image_w, image_h),
        "profile": build_profile_annotations(landmarks, image_w, image_h, pose=pose),
        "indices": INDICES,
        "specVersion": "physiognomy-v1",
    }
