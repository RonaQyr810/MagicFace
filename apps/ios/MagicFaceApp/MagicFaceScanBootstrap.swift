#if canImport(huaga_scan3d)
import huaga_scan3d

/// 按 face3dapp `TabBarView` + `Settings.applySettings` 初始化扫描相机。
enum MagicFaceScanBootstrap {
  static func applyDefaultCamera(scanController: HGFaceScanController) {
    scanController.isTrackerEllipseMaskEnabled = true
    scanController.isDenseEllipseMaskEnabled = true
    scanController.cameraResolution = .resolution1920x1080
    scanController.cameraLens = .wide
    scanController.lowISOMode = false

    let hasTrueDepth = scanController
      .getDepthSensors(facing: .frontFacing, useArKit: false)
      .contains(.stereo)

    if hasTrueDepth {
      applyFrontTrueDepth(scanController)
    } else {
      applyBackMonocular(scanController)
    }

    applyCommonMeshingAndTexturing(scanController)
    MagicFaceTrackerDeviceDefaults.mergeIntoTrackerOptions(&scanController.trackerOptions)
  }

  /// 在 `HGFaceScanView` 挂载后再启动相机预览，避免未建 UI 就 `reset()` 导致崩溃。
  static func startCameraPreview(scanController: HGFaceScanController) {
    scanController.reset()
  }

  /// TrueDepth 前置 + FaceTracker，与 face3dapp `TabBarView` / `Settings.applySettings` 对齐。
  private static func applyFrontTrueDepth(_ scanController: HGFaceScanController) {
    scanController.cameraFacing = .frontFacing

    scanController.trackerOptions.method = .face
    scanController.trackerOptions.focalLengthScale = 1.0
    scanController.trackerOptions.fitBrownFromAppleLUT = true
    scanController.trackerOptions.dedupKeyframePoseHistory = false
    scanController.stereoOptions.method = .none
    scanController.fusionOptions.depthTypes = [.tof]

    // `Settings.applySettings`：FaceTracker + depthSensor=.stereo 的最终态。
    scanController.useDepthSensor = .stereo
    scanController.trackerOptions.useDepthmapForBundleAdjust = true
    scanController.trackerOptions.useDepthmapForPointInit = true
    scanController.fusionOptions.maxDepth = 0.5

    scanController.fusionOptions.applyTrueDepthFaceTrackerSurfelPreset()
    scanController.meshingOptions.meshLaplacianSmoothingIt = 3
    scanController.meshingOptions.meshSimplificationThreshold = 0.01
  }

  /// 无 TrueDepth 时走后置单目，与 face3dapp 默认后置路径一致。
  private static func applyBackMonocular(_ scanController: HGFaceScanController) {
    scanController.cameraFacing = .backFacing
    scanController.useDepthSensor = .none

    scanController.trackerOptions.method = .improved
    scanController.trackerOptions.focalLengthScale = 1.0
    scanController.trackerOptions.fitBrownFromAppleLUT = true
    scanController.trackerOptions.useDepthmapForBundleAdjust = false
    scanController.trackerOptions.useDepthmapForPointInit = false

    scanController.stereoOptions.method = .improved
    scanController.fusionOptions.depthTypes = [.monocular]
    scanController.fusionOptions.maxDepth = 0.0
  }

  private static func applyCommonMeshingAndTexturing(_ scanController: HGFaceScanController) {
    scanController.meshingOptions.meshType = .legacy
    scanController.meshingOptions.holeClosing = true
    scanController.meshingOptions.meshSmoothing = false
    scanController.meshingOptions.meshCleanup = true
    scanController.meshingOptions.tsdfNumVoxels = 256 * 256 * 256
    scanController.meshingOptions.tsdfTraceDistance = 3
    scanController.meshingOptions.meshSimplification = nil
    scanController.texturingOptions.method = .improved
    scanController.texturingOptions.imageQualityType = .gmi
  }
}
#endif
