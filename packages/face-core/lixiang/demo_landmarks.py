"""合成演示用 478 点 — 用于无 MediaPipe 环境下的预览标注。"""

from __future__ import annotations

import math
from typing import List, Tuple

from .annotations import FACE_OVAL_INDICES


def _ellipse(cx: float, cy: float, rx: float, ry: float, angle_deg: float) -> Tuple[float, float]:
    rad = math.radians(angle_deg)
    return (
        cx + rx * math.cos(rad),
        cy + ry * math.sin(rad),
    )


def build_demo_landmarks(pose: str = "front") -> List[Tuple[float, float]]:
    """生成归一化演示 landmarks，正脸为对称椭圆，侧脸略向右转。"""
    landmarks: List[Tuple[float, float]] = [(0.5, 0.5)] * 478
    cx, cy = 0.50, 0.52
    rx, ry = 0.22, 0.30

    # 面部外轮廓
    n = len(FACE_OVAL_INDICES)
    for i, idx in enumerate(FACE_OVAL_INDICES):
        angle = 90 - (i / n) * 360
        landmarks[idx] = _ellipse(cx, cy, rx, ry, angle)

    # 三庭 / 眉 / 眼
    landmarks[10] = (0.50, 0.22)
    landmarks[151] = (0.50, 0.30)
    landmarks[9] = (0.50, 0.33)
    landmarks[168] = (0.50, 0.36)

    # 眉
    for idx, x in [(46, 0.30), (55, 0.34), (107, 0.38), (66, 0.42),
                   (276, 0.70), (285, 0.66), (336, 0.62), (296, 0.58)]:
        landmarks[idx] = (x, 0.36)

    # 眼
    landmarks[33] = (0.32, 0.42)
    landmarks[133] = (0.38, 0.42)
    landmarks[159] = (0.36, 0.40)
    landmarks[145] = (0.36, 0.44)
    landmarks[160] = (0.32, 0.42)
    landmarks[263] = (0.68, 0.42)
    landmarks[362] = (0.62, 0.42)
    landmarks[386] = (0.64, 0.40)
    landmarks[374] = (0.64, 0.44)
    landmarks[385] = (0.68, 0.42)

    # 太阳穴 / 颧骨 / 苹果肌
    landmarks[162] = (0.24, 0.34)
    landmarks[127] = (0.26, 0.38)
    landmarks[356] = (0.76, 0.34)
    landmarks[454] = (0.74, 0.38)
    landmarks[234] = (0.26, 0.48)
    landmarks[123] = (0.30, 0.50)
    landmarks[352] = (0.70, 0.50)
    landmarks[205] = (0.34, 0.52)
    landmarks[50] = (0.36, 0.54)
    landmarks[118] = (0.38, 0.58)
    landmarks[425] = (0.66, 0.52)
    landmarks[280] = (0.64, 0.54)
    landmarks[347] = (0.62, 0.58)

    # 鼻
    landmarks[6] = (0.50, 0.38)
    landmarks[197] = (0.50, 0.42)
    landmarks[1] = (0.50, 0.46)
    landmarks[4] = (0.51, 0.47)
    landmarks[5] = (0.51, 0.48)
    landmarks[2] = (0.50, 0.49)
    landmarks[94] = (0.50, 0.50)
    landmarks[98] = (0.48, 0.49)
    landmarks[327] = (0.52, 0.49)
    landmarks[31] = (0.46, 0.47)
    landmarks[35] = (0.54, 0.47)
    landmarks[48] = (0.45, 0.48)
    landmarks[278] = (0.55, 0.48)

    # 口 / 颏
    landmarks[13] = (0.50, 0.54)
    landmarks[14] = (0.50, 0.55)
    landmarks[17] = (0.50, 0.58)
    landmarks[61] = (0.42, 0.56)
    landmarks[78] = (0.44, 0.55)
    landmarks[291] = (0.58, 0.56)
    landmarks[308] = (0.56, 0.55)
    landmarks[152] = (0.50, 0.68)
    landmarks[148] = (0.48, 0.66)
    landmarks[377] = (0.52, 0.66)
    landmarks[175] = (0.50, 0.70)
    landmarks[172] = (0.30, 0.62)
    landmarks[136] = (0.32, 0.58)
    landmarks[397] = (0.70, 0.62)
    landmarks[365] = (0.68, 0.58)

    if pose == "side":
        shift = 0.06
        for i in range(len(landmarks)):
            x, y = landmarks[i]
            landmarks[i] = (min(0.95, x + shift * (x - 0.5)), y)

    return landmarks
