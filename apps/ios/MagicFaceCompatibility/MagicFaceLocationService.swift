import CoreLocation
import Foundation

enum MagicFaceLocationError: LocalizedError {
  case denied
  case restricted
  case unavailable
  case timedOut
  case geocodeFailed

  var errorDescription: String? {
    switch self {
    case .denied: return "未获得定位权限，请在「设置 → 立相 → 位置」中允许使用"
    case .restricted: return "当前设备限制了定位功能"
    case .unavailable: return "暂时无法获取位置，请确认已开启系统定位服务"
    case .timedOut: return "定位超时，请到信号较好的地方后重试"
    case .geocodeFailed: return "无法解析当前地址，请手动选择现居地"
    }
  }
}

/// 获取当前位置并反查为四级行政区划。
@MainActor
final class MagicFaceLocationService: NSObject, ObservableObject {
  @Published private(set) var isLocating = false

  private let manager = CLLocationManager()
  private let geocoder = CLGeocoder()
  private var locationContinuation: CheckedContinuation<CLLocation, Error>?
  private var authorizationContinuation: CheckedContinuation<Void, Error>?
  private var locationTimeoutTask: Task<Void, Never>?

  override init() {
    super.init()
    manager.delegate = self
    manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
  }

  func requestCurrentRegion() async throws -> MagicFaceRegionSelection {
    guard CLLocationManager.locationServicesEnabled() else {
      throw MagicFaceLocationError.unavailable
    }

    try await ensureAuthorization()

    isLocating = true
    defer { isLocating = false }

    let location = try await requestSingleLocation()
    let placemarks = try await geocoder.reverseGeocodeLocation(location)
    guard let placemark = placemarks.first else {
      throw MagicFaceLocationError.geocodeFailed
    }
    return MagicFaceRegionCatalog.region(from: placemark)
  }

  private func ensureAuthorization() async throws {
    switch manager.authorizationStatus {
    case .authorizedAlways, .authorizedWhenInUse:
      return
    case .restricted:
      throw MagicFaceLocationError.restricted
    case .denied:
      throw MagicFaceLocationError.denied
    case .notDetermined:
      try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
        authorizationContinuation = continuation
        manager.requestWhenInUseAuthorization()
      }
    @unknown default:
      throw MagicFaceLocationError.unavailable
    }
  }

  private func requestSingleLocation() async throws -> CLLocation {
    try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<CLLocation, Error>) in
      locationContinuation = continuation
      locationTimeoutTask?.cancel()
      locationTimeoutTask = Task { @MainActor in
        try? await Task.sleep(nanoseconds: 20_000_000_000)
        guard locationContinuation != nil else { return }
        locationContinuation?.resume(throwing: MagicFaceLocationError.timedOut)
        locationContinuation = nil
      }
      manager.requestLocation()
    }
  }

  private func resolveAuthorizationChange(for status: CLAuthorizationStatus) {
    guard let continuation = authorizationContinuation else { return }
    switch status {
    case .authorizedAlways, .authorizedWhenInUse:
      authorizationContinuation = nil
      continuation.resume()
    case .denied:
      authorizationContinuation = nil
      continuation.resume(throwing: MagicFaceLocationError.denied)
    case .restricted:
      authorizationContinuation = nil
      continuation.resume(throwing: MagicFaceLocationError.restricted)
    case .notDetermined:
      break
    @unknown default:
      authorizationContinuation = nil
      continuation.resume(throwing: MagicFaceLocationError.unavailable)
    }
  }

  private func finishLocation(with result: Result<CLLocation, Error>) {
    locationTimeoutTask?.cancel()
    locationTimeoutTask = nil
    guard let continuation = locationContinuation else { return }
    locationContinuation = nil
    continuation.resume(with: result)
  }
}

extension MagicFaceLocationService: CLLocationManagerDelegate {
  nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    guard let location = locations.last else { return }
    Task { @MainActor in
      finishLocation(with: .success(location))
    }
  }

  nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
    Task { @MainActor in
      if let clError = error as? CLError, clError.code == .locationUnknown {
        // 偶发无信号，继续等待下一次回调或超时。
        return
      }
      finishLocation(with: .failure(error))
    }
  }

  nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    Task { @MainActor in
      resolveAuthorizationChange(for: manager.authorizationStatus)
    }
  }
}
