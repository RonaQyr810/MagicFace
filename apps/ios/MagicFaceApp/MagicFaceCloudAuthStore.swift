#if !MAGICFACE_DEMO_AUTH
import Combine
import Foundation

/// 立相专用云端短信认证 — 封装 YanzhichengAPIClient，无需完整 face3dapp 依赖。
@MainActor
public final class MagicFaceCloudAuthStore: ObservableObject, MagicFaceCloudAuthProviding {
  @Published public private(set) var isAuthLoading = false
  @Published public var authErrorMessage: String?
  @Published public private(set) var userId: String = ""
  @Published public private(set) var phone: String = ""
  @Published public private(set) var isAuthenticated = false

  public init() {
    restoreSession()
  }

  public func sendSmsCode(phone: String) async throws {
    try YanzhichengAPIClient.configuredOrThrow()
    authErrorMessage = nil
    isAuthLoading = true
    defer { isAuthLoading = false }
    _ = try await YanzhichengAPIClient.sendSmsCode(phone: normalizePhone(phone))
  }

  public func verifySmsCode(phone: String, code: String) async throws {
    try YanzhichengAPIClient.configuredOrThrow()
    authErrorMessage = nil
    isAuthLoading = true
    defer { isAuthLoading = false }
    let response = try await YanzhichengAPIClient.verifySmsCode(
      phone: normalizePhone(phone),
      code: code.trimmingCharacters(in: .whitespacesAndNewlines)
    )
    KeychainTokenStore.save(
      accessToken: response.accessToken,
      userId: response.user.id,
      phone: response.user.phone
    )
    userId = response.user.id
    self.phone = response.user.phone
    isAuthenticated = true
    UserDefaults.standard.set(response.user.id, forKey: "magicface.userId")
    UserDefaults.standard.set(response.user.phone, forKey: "magicface.userName")
    authErrorMessage = nil
  }

  public func signOut() {
    KeychainTokenStore.clearAll()
    userId = ""
    phone = ""
    isAuthenticated = false
    UserDefaults.standard.removeObject(forKey: "magicface.userId")
    UserDefaults.standard.removeObject(forKey: "magicface.userName")
  }

  /// 将本地完善资料同步到颜知城 `/api/v1/auth/me`。
  public func syncProfileToCloud(_ profile: MagicFaceUserProfile) async {
    guard let token = KeychainTokenStore.accessToken(), !token.isEmpty else { return }
    do {
      var avatarURL = YanzhichengAPIClient.placeholderAvatarURL(userId: userId)
      if let image = profile.avatarImage {
        avatarURL = try await YanzhichengAPIClient.uploadAvatarImage(userToken: token, image: image)
      }
      let year = Calendar.current.component(.year, from: profile.birthDate)
      let month = Calendar.current.component(.month, from: profile.birthDate)
      let gender: String = {
        switch profile.gender {
        case .male: return "male"
        case .female: return "female"
        case .other: return "other"
        case .none: return "other"
        }
      }()
      _ = try await YanzhichengAPIClient.updateProfile(
        userToken: token,
        nickname: profile.nickname,
        gender: gender,
        birthYear: year,
        birthMonth: month,
        avatarURL: avatarURL,
        heightCm: nil,
        weightKg: nil,
        interestTags: []
      )
    } catch {
      authErrorMessage = error.localizedDescription
    }
  }

  private func restoreSession() {
    guard let token = KeychainTokenStore.accessToken(),
          let storedPhone = KeychainTokenStore.phone(),
          !token.isEmpty else { return }
    userId = KeychainTokenStore.userId() ?? ""
    phone = storedPhone
    isAuthenticated = true
    UserDefaults.standard.set(userId, forKey: "magicface.userId")
    UserDefaults.standard.set(phone, forKey: "magicface.userName")
  }

  private func normalizePhone(_ raw: String) -> String {
    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    let digits = trimmed.filter { $0.isNumber || $0 == "+" }
    if digits.hasPrefix("+") { return digits }
    if digits.hasPrefix("86") && digits.count >= 13 { return "+\(digits)" }
    if digits.count == 11 { return "+86\(digits)" }
    return trimmed
  }
}
#endif
