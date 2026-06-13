#if canImport(huaga_scan3d)
import Foundation
import huaga_scan3d

/// 全 App 共享一个 `HGFaceScanController`，与 face3dapp `SharedScanControllerStore` 一致。
@MainActor
final class MagicFaceSharedScanStore: ObservableObject {
  private(set) var controller: HGFaceScanController?

  func ensureController() -> HGFaceScanController {
    if let controller { return controller }
    let created = HGFaceScanController()
    controller = created
    objectWillChange.send()
    return created
  }

  func controllerIfNeeded() -> HGFaceScanController {
    ensureController()
  }

  func stopIfIdle() {
    controller?.stopScan()
  }
}
#endif
