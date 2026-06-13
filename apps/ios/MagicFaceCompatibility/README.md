# MagicFace — iOS 模块

## 目录

```
apps/ios/
├── MagicFaceApp/              # 可运行 App（@main 入口）
├── MagicFaceCompatibility/    # 核心 UI + 算法桥接
├── Assets.xcassets/
├── project.yml              # XcodeGen 工程定义
└── scripts/link-cloud-auth.sh
```

## 文件

- `MagicFaceCompatibilityEngine.swift` — 本地适配算法（与 Python face-core 对齐）
- `MagicFaceAPIClient.swift` — MagicFace FastAPI 客户端
- `MagicFaceCompatibilityFlowView.swift` — 双人匹配 + 邀请 + 报告 UI
- `MagicFaceSplashView.swift` — 开屏 + `MagicFaceAppRootView` 根路由
- `MagicFaceSmsAuthView.swift` — 短信验证码登录（Figma 视觉 + 云端 Auth）
- `MagicFaceProfileSetupView.swift` — 完善资料（Figma 30:17）
- `MagicFaceUserProfile.swift` — 用户资料模型
- `MagicFaceRegisterSuccessView.swift` — 注册成功（Figma 73:17）
- `MagicFaceMainTabView.swift` — 主 Tab：面相 / 匹配 / 分析 / 邀请 / 我的
- `MagicFaceAstroEngine.swift` — 关系分析（出生日期 + MBTI）
- `MagicFaceAuthView.swift` — 旧版姓名+密码（保留，可弃用）

## 你的方案选择（已确认）

| 项 | 选择 |
|----|------|
| 工程 | MagicFace iOS App（`MagicFaceApp` Xcode 工程） |
| V1 功能 | 单人分析、双人匹配、邀请、分析+MBTI |
| 人脸输入 | 3D 扫描 + 照片双模式 |
| 算法 | 混合：本地 `HGFaceBeautyProportionAnalysis`，匹配/报告走 FastAPI |
| UI | Figma 全量（开屏→短信登录→完善资料→注册成功→主 Tab） |
| 账号 | face3dapp 短信 + 颜知城 JWT |

## 创建 Xcode 工程

```bash
# 1. 链接云端认证源文件（来自 /Documents/ios/face3dapp）
chmod +x apps/ios/scripts/link-cloud-auth.sh
./apps/ios/scripts/link-cloud-auth.sh

# 2. 链接 3D 扫描 SDK（huaga_scan3d + huaga_tao + Settings.swift）
chmod +x apps/ios/scripts/link-scan3d.sh
./apps/ios/scripts/link-scan3d.sh

# 若提示缺少 huaga_scan3d.framework，先在 Documents/ios 编译 SDK：
#   cd ~/Documents/ios && pod install
#   open banach_workspace.xcworkspace
#   # 选择 huaga_scan3d_framework → Release / 真机 → Build
# 然后重新执行 link-scan3d.sh

# 3. 安装 XcodeGen 后生成工程
brew install xcodegen   # 若未安装
cd apps/ios && xcodegen generate

# 4. 在 Xcode 中打开 MagicFaceApp.xcodeproj（真机运行扫描）
# 5. 取消 MagicFaceCloudAuthBridge.swift 中 AuthSessionStore extension 注释
```

无 XcodeGen 时：手动新建 iOS App，拖入 `MagicFaceApp/`、`MagicFaceCompatibility/`、`Assets.xcassets/` 全部 Swift 文件。

## 注册流程

```
开屏 → 短信登录/注册 → 完善资料 → 注册成功 → 主 Tab
```

## 算法链路

```
照片/3D扫描 → HGFaceBeautyProportionAnalysis（本地 MediaPipe）
           → MagicFaceCompatibilityEngine.metrics / profile
           → 单人报告 / 双人匹配（本地或 POST /compatibility/match）
分析：MagicFaceUserProfile.birthDate + MBTI → MagicFaceAstroEngine
```

## 依赖

- iOS 15+
- `huaga_scan3d.framework`（`/Documents/ios/framework/`，含 MediaPipe）
- 可选：face3dapp `AuthSessionStore` + `YanzhichengAPIClient`（短信登录）
- 可选：FastAPI `packages/api`（匹配记录、邀请码）
