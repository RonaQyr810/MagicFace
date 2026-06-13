#if canImport(huaga_scan3d)
import UIKit
import huaga_scan3d

/// 合并 face3dapp 内置的设备 tracker 默认值（`tracker_defaults_iphone.json` 等）。
enum MagicFaceTrackerDeviceDefaults {
  private static let resourceIPhone = "tracker_defaults_iphone"
  private static let resourceIPad = "tracker_defaults_ipad"

  private static let mergeBlacklist: Set<String> = [
    "Algorithm",
    "TrackerResolution",
    "ConvertYUV2BGR",
    "FocalLengthScale",
    "FitBrownFromAppleLUT",
    "DedupKeyframePoseHistory",
    "LensModel",
    "BrownDistortion",
    "UseDepthmapForModelInit",
    "UseDepthmapForPointInit",
    "UseDepthmapForBundleAdjust",
  ]

  static func mergeIntoTrackerOptions(_ options: inout HGTrackerOptions) {
    guard let baseString = HGOptionsConvert.optionsToString(options: options),
          let baseData = baseString.data(using: .utf8),
          var base = try? JSONSerialization.jsonObject(with: baseData) as? [String: Any] else {
      return
    }

    let name = UIDevice.current.userInterfaceIdiom == .pad ? resourceIPad : resourceIPhone
    guard let url = Bundle.main.url(forResource: name, withExtension: "json") else {
      return
    }
    guard let data = try? Data(contentsOf: url),
          let overlay = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
      return
    }

    for (key, value) in overlay {
      if key.hasPrefix("_") { continue }
      if mergeBlacklist.contains(key) { continue }
      base[key] = value
    }

    guard JSONSerialization.isValidJSONObject(base),
          let out = try? JSONSerialization.data(withJSONObject: base, options: []),
          let jsonString = String(data: out, encoding: .utf8),
          let merged: HGTrackerOptions = HGOptionsConvert.stringToOptions(jsonString: jsonString) else {
      return
    }
    options = merged
  }
}
#endif
