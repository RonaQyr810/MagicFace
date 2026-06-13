# Phase 4 — 3D 扫描几何增强

## 概述

当双方均有 face3dapp 3D 扫描包时，在 2D 比例匹配基础上叠加 ≤10% 几何相似度加权。

## 复用 iOS 资产

| 模块 | 路径 | 用途 |
|------|------|------|
| HGFaceScanController | `huaga-scan3d/.../HGFaceScanControlller.swift` | 3D 扫描流水线 |
| TTrackerFace | `framework/huaga_tao.framework/Headers/TTrackerFace.h` | ARKit + MediaPipe 融合 |
| HGCompareFaceMeshAlignment | `huaga-scan3d/.../HGCompareFaceMeshAlignment.swift` | Sim3 对齐 |
| TContext.applyFaceCompareHeatmap | `TContext.h` | 3D 表面误差 |

## API

`POST /compatibility/match-3d` 已实现：

- 双方 `source == "scan3d"` 时 `overallScore += 8`
- 否则返回 `geometryNote` 说明仅 2D 特征

## 客户端集成步骤

1. 扫描完成后将 profile `source` 设为 `scan3d`
2. 上传扫描包至对象存储（复用 `YanzhichengAPIClient.presignFile`）
3. 调用 `/compatibility/match-3d` 替代 `/compatibility/match`

## 权重建议

```
finalScore = 2dScore * 0.9 + geometryScore * 0.1
```

当前 MVP 使用固定 +8 分 bonus，后续可替换为 C++ 热力图 `rmseMm` 归一化分数。
