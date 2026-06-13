"""MediaPipe 478 landmark indices aligned with iOS HGFaceBeautyProportionAnalysis."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Dict, List, Optional, Tuple

import math


@dataclass(frozen=True)
class Point:
    x: float
    y: float


# Core landmark indices (MediaPipe Face Landmarker 478 topology)
INDICES = {
    "nose_tip": 1,
    "nose_bridge": 6,
    "nose_base": 94,
    "upper_lip": 13,
    "lower_lip": 17,
    "mouth_left": 61,
    "mouth_right": 291,
    "chin": 152,
    "jaw_left": 172,
    "jaw_right": 397,
    "brow_left": 107,
    "brow_right": 336,
    "brow_tail_left": 46,
    "brow_tail_right": 276,
    "eye_inner_left": 133,
    "eye_inner_right": 362,
    "eye_outer_left": 33,
    "eye_outer_right": 263,
    "temple_left": 162,
    "temple_right": 356,
    "cheek_left": 234,
    "cheek_right": 454,
    "nostril_left": 31,
    "nostril_right": 35,
    "forehead": 10,
    "glabella": 151,
    "chin_left": 148,
    "chin_right": 377,
    "hairline_synthetic": 10000,
}


def augment_hairline(pts: Dict[int, Point], image_w: float, image_h: float) -> None:
    """Synthetic hairline point 10000 — matches iOS augmentPoint10000LikeExtract."""
    p10 = pts.get(10)
    p151 = pts.get(151)
    if not p10 or not p151:
        return
    dist = math.hypot(p10.x - p151.x, p10.y - p151.y)
    ext = dist * 1.5
    cx = max(0, min(round(p10.x), image_w - 1))
    cy = max(0, min(round(p10.y - ext), image_h - 1))
    pts[10000] = Point(cx, cy)


def get_point(pts: Dict[int, Point], *indices: int) -> Optional[Point]:
    for idx in indices:
        if idx in pts:
            return pts[idx]
    return None


def horizontal_width(pts: Dict[int, Point], left: int, right: int) -> Optional[float]:
    l, r = pts.get(left), pts.get(right)
    if not l or not r:
        return None
    return abs(r.x - l.x)


def angle_degrees(a: Point, b: Point, c: Point) -> float:
    """Angle ABC in degrees."""
    ba = (a.x - b.x, a.y - b.y)
    bc = (c.x - b.x, c.y - b.y)
    dot = ba[0] * bc[0] + ba[1] * bc[1]
    mag_ba = math.hypot(*ba)
    mag_bc = math.hypot(*bc)
    if mag_ba < 1e-6 or mag_bc < 1e-6:
        return 180.0
    cos_angle = max(-1.0, min(1.0, dot / (mag_ba * mag_bc)))
    return math.degrees(math.acos(cos_angle))


def slope(p1: Point, p2: Point) -> float:
    dx = p2.x - p1.x
    if abs(dx) < 1e-6:
        return 0.0
    return (p2.y - p1.y) / dx


def landmarks_from_normalized(
    normalized: List[Tuple[float, float]], image_w: float, image_h: float
) -> Dict[int, Point]:
    pts: Dict[int, Point] = {}
    for i, (nx, ny) in enumerate(normalized):
        pts[i] = Point(nx * image_w, ny * image_h)
    augment_hairline(pts, image_w, image_h)
    return pts
