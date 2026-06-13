# MediaPipe 478 → 面相适配度特征映射表

本文档将《面相适配度对照表》中的 dlib 68 点语义映射到 MediaPipe Face Landmarker 478 点拓扑，与 iOS `HGFaceBeautyProportionAnalysis` 保持一致。

## 坐标系约定

- 图像坐标：原点在左上角，X 向右，Y 向下
- 所有比例特征使用脸宽/脸高归一化，消除分辨率差异
- 合成点 `10000`：发际线外推点（由点 10、151 外推 1.5 倍距离）

## 核心 Landmark 索引

| 语义 | MediaPipe 478 索引 | 备用索引 |
|------|-------------------|----------|
| 鼻尖 | 1 | — |
| 鼻根/山根 | 6 | 168 |
| 鼻底/人中上缘 | 94 | 2, 13 |
| 上唇中点 | 13 | 0 |
| 下唇底 | 17 | 14 |
| 左嘴角 | 61 | 78 |
| 右嘴角 | 291 | 308 |
| 下巴尖 | 152 | — |
| 左下颌角 | 172 | 127 |
| 右下颌角 | 397 | 356 |
| 左眉中/眉峰 | 107 | 55 |
| 右眉中/眉峰 | 336 | 285 |
| 左眉尾 | 46 | 53 |
| 右眉尾 | 276 | 283 |
| 左内眼角 | 133 | 130 |
| 右内眼角 | 362 | 359 |
| 左外眼角 | 33 | — |
| 右外眼角 | 263 | — |
| 左太阳穴/颞部 | 162 | 127 |
| 右太阳穴/颞部 | 356 | 454 |
| 左颧骨 | 234 | — |
| 右颧骨 | 454 | — |
| 左鼻翼 | 31 | 48 |
| 右鼻翼 | 35 | 278 |
| 发际线（合成） | 10000 | 10 外推 |
| 额头中心 | 10 | — |
| 眉间 | 9 | 151 |

## 34 项特征映射与阈值

阈值配置文件：`packages/face-core/magicface/thresholds.json`

| 编号 | 特征名 | 计算公式 | 判定阈值 |
|------|--------|----------|----------|
| 1 | 面宽≈面长 | `faceRatio = faceHeight / faceWidth` | 0.95 ~ 1.05 |
| 2 | 下颌圆润 | `angle(172, 152, 397)` | > 150° |
| 3 | 下颌角明显 | `angle(172, 152, 397)` | < 130° |
| 4 | 面长>面宽 | `faceRatio` | ≥ 1.1 |
| 5 | 额宽下窄 | `jawWidth / templeWidth` | ≤ 0.85 |
| 6 | 颧骨最宽 | `cheekWidth > jawWidth && cheekWidth > templeWidth` | 布尔 |
| 7 | 天庭长 | `upperCourt / faceHeight` | > 0.35 |
| 8 | 人庭长 | `middleCourt / faceHeight` | > 0.40 |
| 9 | 地格长 | `lowerCourt / faceHeight` | > 0.35 |
| 10 | 额部宽阔 | `templeWidth / faceWidth` | > 0.80 |
| 11 | 额部较窄 | `templeWidth / faceWidth` | < 0.65 |
| 12 | 前额突出圆润 | 2D 简化：眉骨-鼻根连线斜率 | > 30° |
| 13 | 眉形平直 | `slope(107, 336)` | \|k\| < 0.05 |
| 14 | 眉尾上扬 | `slope(46, 107)` 或整体眉线 | k < -0.2 |
| 15 | 眉尾下垂 | 眉线斜率 | k > 0.2 |
| 16 | 眼裂较长 | `eyeWidth / faceWidth` | > 0.18 |
| 17 | 眼裂较短 | `eyeWidth / faceWidth` | < 0.10 |
| 18 | 外眼角高于内眼角 | `outerEyeY - innerEyeY` | < 0（Y 向下为正） |
| 19 | 外眼角低于内眼角 | 同上 | > 5px 归一化 |
| 20 | 鼻梁突出 | `\|noseTipX - noseBridgeX\| / faceWidth` | > 0.04 |
| 21 | 鼻梁较平 | 同上 | < 0.02 |
| 22 | 鼻尖圆润 | `noseHeight / noseWidth` | < 0.8 |
| 23 | 鼻尖收窄 | `noseWidth / chinWidth` | < 0.5 |
| 24 | 人中长 | `(lipTopY - noseBaseY) / faceHeight` | > 0.12 |
| 25 | 人中短 | 同上 | < 0.06 |
| 26 | 唇体饱满 | `(lipBottomY - lipTopY) / faceHeight` | > 0.05 |
| 27 | 唇厚较薄 | 同上 | < 0.02 |
| 28 | 嘴角高于水平 | `mouthCenterY - cornerY` | > 0 |
| 29 | 嘴角低于水平 | 同上 | < 0 |
| 30 | 下颌圆润(2) | 同 #2 | > 150° |
| 31 | 下颌宽大 | `jawWidth / cheekWidth` | > 0.95 |
| 32 | 下巴收窄 | `chinWidth / jawWidth` | ≤ 0.6 |
| 33 | 耳长较长 | 478 外推点不可用 | N/A |
| 34 | 耳垂明显 | 478 外推点不可用 | N/A |

## A/B/C 维度映射规则

### 脸型 (faceShape)

| 等级 | 标签 | 判定条件 |
|------|------|----------|
| A 圆润型 | 高亲和力 | 圆脸/鹅蛋脸 或 jawAngle>150° 且 faceRatio<1.1 |
| B 力量型 | 决断力 | 方脸 或 jawRatio>0.93 |
| C 智慧型 | 思维敏捷 | 长脸/心形脸 或 faceRatio≥1.1 且 templeRatio>1.04 |

### 眉眼系统 (browEye)

| 标签 | 判定条件 |
|------|----------|
| strongBrow_softEye | 眉浓密(眉线斜率明显) + 圆眼(眼裂短) |
| softBrow_sharpEye | 眉平直 + 眼尾上扬 |
| bothSoft | 眉淡 + 眼圆大 |

### 鼻耳系统 (noseEar)

| 标签 | 判定条件 |
|------|----------|
| noseStrong | 鼻梁突出 + 鼻尖圆润 |
| earStrong | 耳部不可用，默认 balanced；3D 扫描增强后可判 |
| balanced | 鼻梁较平 |

### 唇颏系统 (lipChin)

| 标签 | 判定条件 |
|------|----------|
| lipStrong | 唇饱满 + 下巴收窄 |
| chinStrong | 唇薄 + 下颌角明显 |
| balanced | 其他 |

## 与 iOS 代码对齐

以下索引与 `HGFaceBeautyProportionAnalysis.swift` 完全一致：

- 天庭 / 人庭 / 地格：发际 10000、眉 107/336、鼻底 94、颏 152
- 面相格局（五官分段）：234/127/162, 33/130, 133, 362, 263/359, 454/356
- 宽度：颞 162-356、颧 234-454、下颌 172-397、下巴 148-377
