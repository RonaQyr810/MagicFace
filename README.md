# MagicFace — 面相适配度 iOS App

基于《面相适配度对照表》的面相匹配产品。以 MediaPipe 478 点特征提取为核心，实现单人画像、双人匹配、异步邀请、理想型推荐，3D 扫描为可选增强。

## 仓库结构

```
MagicFace/
├── apps/ios/                       # iOS 客户端（SwiftUI）
│   ├── MagicFaceApp/                 # App 入口与主界面
│   ├── MagicFaceCompatibility/       # 适配引擎 + 匹配 UI + API 客户端
│   └── Assets.xcassets/
├── packages/
│   ├── face-core/                  # Python 特征提取 + 匹配算法（本地开发用）
│   └── api/                        # FastAPI 后端（本地开发用）
├── docs/
│   ├── landmark-mapping.md         # MediaPipe 478 → 34 项特征映射
│   └── compatibility-rules.md      # 匹配规则代码化
└── data/archetype-templates/       # 报告模版 JSON
```

> 网页相关能力（如邀请页）已内嵌于 iOS App，不再维护独立 Web 客户端。

## 品牌资源

| 用途 | 源文件 | 项目路径 |
|------|--------|----------|
| App 图标 | 紫粉渐变人脸网格图标 (1024×1024) | `assets/brand/app-icon-1024.png` |
| 开屏页 | MagicFace 全屏 splash | `assets/brand/splash-screen.png` |

iOS 资源：`apps/ios/Assets.xcassets/`（AppIcon + MagicFaceSplash）

## 快速启动

### 1. 后端 API（可选，本地开发）

```bash
cd packages/face-core
pip install -r requirements.txt

cd ../api
pip install -r requirements.txt
chmod +x run.sh
./run.sh
# → http://localhost:8788
```

> 图片分析需 `face_landmarker.task`，放置于 `packages/face-core/models/`。无模型时可用 `/profiles/from-landmarks` 演示端点。

### 2. iOS App

```bash
# 链接云端认证源文件（来自 /Documents/ios/face3dapp）
chmod +x apps/ios/scripts/link-cloud-auth.sh
./apps/ios/scripts/link-cloud-auth.sh

# 用 Xcode 打开
open apps/ios/MagicFaceApp.xcodeproj
```

与 `HGFaceBeautyProportionAnalysis` 桥接：

```swift
let profile = MagicFaceCompatibilityEngine.profile(userId: "me", from: beautyOutput)
```

## API 端点

| 方法 | 路径 | 说明 |
|------|------|------|
| POST | `/profiles` | 上传正脸图建档 |
| POST | `/profiles/from-landmarks` | 归一化 landmark 建档 |
| POST | `/compatibility/match` | 双人适配度 |
| GET | `/compatibility/matches` | 匹配记录 |
| POST | `/invites` | 生成邀请码 |
| POST | `/invites/{code}/complete` | 完成异步匹配 |
| POST | `/archetypes/match` | 理想型 Top-N |
| POST | `/compatibility/match-3d` | 3D 增强匹配 |

## 算法

- **互补增强**（30%）：A/B/C 维度差异最大化
- **相似共振**（20%）：天庭地格与面相格局比例余弦相似度
- **价值观锚点**（50%）：鼻耳/唇颏/脸型标签一致性

## 免责声明

本分析基于传统相学参考体系，仅供娱乐与文化探索，不代表现代科学结论。
