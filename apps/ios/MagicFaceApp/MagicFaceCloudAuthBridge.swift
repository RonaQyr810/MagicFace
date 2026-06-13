#if canImport(Foundation)
import Foundation

/// 将 face3dapp `AuthSessionStore` 桥接到 `MagicFaceCloudAuthProviding`。
/// 链接 CloudAuth 源文件后取消注释并 import。
/*
import Combine

extension AuthSessionStore: MagicFaceCloudAuthProviding {
  var isAuthLoading: Bool { isLoading }
  var authErrorMessage: String? { lastError }

  func sendSmsCode(phone: String) async throws {
    _ = try await sendSmsCode(phone: phone)
  }

  func verifySmsCode(phone: String, code: String) async throws {
    _ = try await verifySmsCode(phone: phone, code: code)
  }
}
*/

#endif
