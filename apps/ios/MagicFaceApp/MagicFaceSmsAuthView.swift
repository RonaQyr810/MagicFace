import SwiftUI

/// 短信验证码登录/注册 — Figma 1:78 紫粉视觉 + face3dapp 云端 AuthSessionStore。
public struct MagicFaceSmsAuthView<Auth: MagicFaceCloudAuthProviding>: View {
  public enum Mode { case login, register }

  @ObservedObject public var auth: Auth
  public var mode: Mode
  public var onVerified: () -> Void
  public var onToggleMode: () -> Void

  @State private var phone = ""
  @State private var code = ""
  @State private var cooldown = 0
  @State private var localError: String?
  @State private var isSending = false
  @State private var isVerifying = false
  @State private var agreedPolicy = false
  @State private var cooldownTask: Task<Void, Never>?
  @State private var showPrivacyConsentAlert = false
  @State private var activePolicyDocument: MagicFacePolicyDocument?
  @State private var pendingConsentAction: PendingConsentAction?

  private enum PendingConsentAction {
    case verify, sendCode
  }

  public init(
    auth: Auth,
    mode: Mode,
    onVerified: @escaping () -> Void,
    onToggleMode: @escaping () -> Void
  ) {
    self.auth = auth
    self.mode = mode
    self.onVerified = onVerified
    self.onToggleMode = onToggleMode
  }

  public var body: some View {
    ZStack {
      MagicFacePageBackground()
        .onTapGesture { MagicFaceKeyboard.dismiss() }

      ScrollView {
        VStack(spacing: 0) {
          Spacer().frame(height: 88)

          appIconBlock
            .padding(.bottom, 12)

          MagicFaceBrandTitle(.compact)
            .padding(.bottom, 28)

          VStack(spacing: 14) {
          Text(mode == .register ? "注册" : "登录")
            .font(.system(size: 22, weight: .semibold))
            .foregroundColor(MagicFaceTheme.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)

          Text(mode == .register ? "验证码将发送至你的手机" : "欢迎回来")
            .font(.system(size: 14))
            .foregroundColor(MagicFaceTheme.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)

          MagicFaceAuthField(
            icon: "phone.fill",
            iconBg: MagicFaceTheme.fieldIconBgPhone,
            iconColor: MagicFaceTheme.fieldIconColorPhone,
            placeholder: "请输入手机号",
            text: $phone,
            keyboard: .phonePad,
            textContentType: .telephoneNumber
          )

          HStack(spacing: 10) {
            MagicFaceAuthField(
              icon: "lock.fill",
              iconBg: MagicFaceTheme.fieldIconBgCode,
              iconColor: MagicFaceTheme.fieldIconColorCode,
              placeholder: "6 位验证码",
              text: $code,
              keyboard: .numberPad,
              textContentType: .oneTimeCode
            )
            Button(action: sendCode) {
              Text(cooldown > 0 ? "\(cooldown)s" : (isSending ? "…" : "获取验证码"))
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(MagicFaceTheme.purple)
                .frame(width: 96, height: 51)
                .background(MagicFaceTheme.surfaceGlass)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(MagicFaceTheme.border, lineWidth: 1.3))
                .cornerRadius(14)
            }
            .disabled(cooldown > 0 || isSending || phone.trimmingCharacters(in: .whitespaces).isEmpty)
          }

          if let err = localError ?? auth.authErrorMessage {
            Text(err)
              .font(.footnote)
              .foregroundColor(MagicFaceTheme.error)
          }

          Button(action: verify) {
            Text(isVerifying || auth.isAuthLoading ? "验证中…" : (mode == .register ? "立即注册" : "立即登录"))
              .font(.system(size: 16, weight: .medium))
              .foregroundColor(.white)
              .frame(maxWidth: .infinity)
              .frame(height: 52)
              .background(MagicFaceTheme.primaryButtonGradient)
              .cornerRadius(14)
          }
          .disabled(isVerifying || auth.isAuthLoading)

          MagicFacePolicyConsentRow(
            agreed: $agreedPolicy,
            onOpenUserAgreement: { activePolicyDocument = .userAgreement },
            onOpenPrivacyPolicy: { activePolicyDocument = .privacyPolicy }
          )

          HStack(spacing: 4) {
            Text(mode == .register ? "已有账户？" : "没有账户？")
              .font(.subheadline)
              .foregroundColor(MagicFaceTheme.textSecondary)
            Button(mode == .register ? "立即登录" : "立即注册", action: onToggleMode)
              .font(.subheadline.weight(.medium))
              .foregroundColor(MagicFaceTheme.purpleSoft)
          }
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 32)
        .background(
          RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(MagicFaceTheme.authCardGradient)
        )
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.white.opacity(0.5), lineWidth: 1.3))
        .shadow(color: MagicFaceTheme.purpleDeep.opacity(0.10), radius: 16, y: 10)
        .padding(.horizontal, 20)

          Spacer(minLength: 24)
        }
      }
      .scrollDismissesKeyboard(.interactively)
    }
    .magicFaceKeyboardDismissToolbar()
    .sheet(item: $activePolicyDocument) { document in
      MagicFacePolicyDocumentSheet(document: document)
    }
    .alert("提示", isPresented: $showPrivacyConsentAlert) {
      Button("同意") {
        agreedPolicy = true
        localError = nil
        switch pendingConsentAction {
        case .verify:
          performVerify()
        case .sendCode:
          performSendCode()
        case .none:
          break
        }
        pendingConsentAction = nil
      }
      Button("取消", role: .cancel) {
        pendingConsentAction = nil
      }
    } message: {
      Text("登录前需阅读并同意《用户协议》和《隐私政策》")
    }
    .onDisappear { cooldownTask?.cancel() }
  }

  @ViewBuilder
  private var appIconBlock: some View {
    ZStack {
      Circle()
        .fill(
          RadialGradient(
            colors: [MagicFaceTheme.purpleLight.opacity(0.45), Color.clear],
            center: .center,
            startRadius: 10,
            endRadius: 80
          )
        )
        .frame(width: 150, height: 150)
      MagicFaceBrandLogo(size: 130, cornerRadius: 28)
    }
  }

  private func sendCode() {
    guard ensurePrivacyConsentOrPrompt(for: .sendCode) else { return }
    performSendCode()
  }

  private func verify() {
    guard ensurePrivacyConsentOrPrompt(for: .verify) else { return }
    performVerify()
  }

  private func ensurePrivacyConsentOrPrompt(for action: PendingConsentAction) -> Bool {
    guard agreedPolicy else {
      pendingConsentAction = action
      localError = "请先勾选并同意《用户协议》和《隐私政策》"
      showPrivacyConsentAlert = true
      return false
    }
    return true
  }

  private func performSendCode() {
    MagicFaceKeyboard.dismiss()
    localError = nil
    let normalized = normalizedPhoneDigits(phone)
    guard normalized.count == 11 else {
      localError = "请输入 11 位中国大陆手机号"
      return
    }
    isSending = true
    Task {
      do {
        try await auth.sendSmsCode(phone: phone)
        isSending = false
        startCooldown(60)
      } catch {
        isSending = false
        localError = error.localizedDescription
      }
    }
  }

  private func performVerify() {
    MagicFaceKeyboard.dismiss()
    localError = nil
    let normalized = normalizedPhoneDigits(phone)
    guard normalized.count == 11 else {
      localError = "请输入 11 位中国大陆手机号"
      return
    }
    let trimmedCode = code.trimmingCharacters(in: .whitespacesAndNewlines)
    guard trimmedCode.count >= 4 else {
      localError = "请输入短信验证码"
      return
    }
    isVerifying = true
    Task {
      do {
        try await auth.verifySmsCode(phone: phone, code: trimmedCode)
        isVerifying = false
        onVerified()
      } catch {
        isVerifying = false
        localError = error.localizedDescription
      }
    }
  }

  private func normalizedPhoneDigits(_ raw: String) -> String {
    raw.filter(\.isNumber)
  }

  private func startCooldown(_ seconds: Int) {
    cooldown = seconds
    cooldownTask?.cancel()
    cooldownTask = Task {
      while cooldown > 0, !Task.isCancelled {
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        await MainActor.run { cooldown -= 1 }
      }
    }
  }
}

/// 云端认证协议 — Xcode 工程中链接 face3dapp 的 `AuthSessionStore` 后由其 conform。
public protocol MagicFaceCloudAuthProviding: ObservableObject {
  var isAuthLoading: Bool { get }
  var authErrorMessage: String? { get }
  func sendSmsCode(phone: String) async throws
  func verifySmsCode(phone: String, code: String) async throws
  func signOut()
}

/// 本地演示用认证（无云端）。
public final class MagicFaceLocalAuthProvider: ObservableObject, MagicFaceCloudAuthProviding {
  @Published public var isAuthLoading = false
  @Published public var authErrorMessage: String?
  @Published public private(set) var userId = ""
  @Published public private(set) var phone = ""

  public init() {}

  public func sendSmsCode(phone: String) async throws {
    let trimmed = phone.trimmingCharacters(in: .whitespaces)
    guard trimmed.count >= 11 else { throw MagicFaceLocalAuthError.invalidPhone }
    try await Task.sleep(nanoseconds: 400_000_000)
  }

  public func verifySmsCode(phone: String, code: String) async throws {
    isAuthLoading = true
    defer { isAuthLoading = false }
    guard code.count >= 4 else { throw MagicFaceLocalAuthError.invalidCode }
    self.phone = phone
    userId = "local-" + String(UUID().uuidString.prefix(8))
    UserDefaults.standard.set(userId, forKey: "magicface.userId")
    UserDefaults.standard.set(phone, forKey: "magicface.userName")
  }

  public func signOut() {
    userId = ""
    phone = ""
    authErrorMessage = nil
    UserDefaults.standard.removeObject(forKey: "magicface.userId")
    UserDefaults.standard.removeObject(forKey: "magicface.userName")
  }

  enum MagicFaceLocalAuthError: LocalizedError {
    case invalidPhone, invalidCode
    var errorDescription: String? {
      switch self {
      case .invalidPhone: return "请输入有效手机号"
      case .invalidCode: return "验证码不正确"
      }
    }
  }
}
