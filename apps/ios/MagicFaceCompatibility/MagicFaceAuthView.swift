import SwiftUI

/// 注册 / 登录页 — 对齐 Figma「面相分析app」节点 1:78，使用品牌 App Icon。
public struct MagicFaceAuthView: View {
  public enum Mode {
    case register, login
  }

  @Binding public var isAuthenticated: Bool
  @Binding public var needsProfileSetup: Bool
  @Binding public var userName: String
  @Binding public var userId: String

  @State private var mode: Mode = .login
  @State private var name = ""
  @State private var password = ""
  @State private var errorMessage: String?

  public init(
    isAuthenticated: Binding<Bool>,
    needsProfileSetup: Binding<Bool>,
    userName: Binding<String>,
    userId: Binding<String>
  ) {
    _isAuthenticated = isAuthenticated
    _needsProfileSetup = needsProfileSetup
    _userName = userName
    _userId = userId
  }

  public var body: some View {
    ZStack {
      LinearGradient(
        colors: [
          Color(red: 0.95, green: 0.93, blue: 1.0),
          Color.white,
        ],
        startPoint: .top,
        endPoint: .bottom
      )
      .ignoresSafeArea()

      ambientBlob(
        color: Color(red: 0.82, green: 0.65, blue: 0.99, opacity: 0.33),
        size: CGSize(width: 392, height: 431),
        offset: CGSize(width: -40, height: -123)
      )
      ambientBlob(
        color: Color(red: 0.99, green: 0.65, blue: 0.84, opacity: 0.2),
        size: CGSize(width: 211, height: 238),
        offset: CGSize(width: -55, height: 240),
        blur: 40
      )
      ambientBlob(
        color: Color(red: 0.99, green: 0.65, blue: 0.84, opacity: 0.2),
        size: CGSize(width: 265, height: 247),
        offset: CGSize(width: 120, height: 32),
        blur: 40
      )

      VStack(spacing: 0) {
        Spacer().frame(height: 88)

        ZStack {
          Circle()
            .fill(
              RadialGradient(
                colors: [
                  Color(red: 0.91, green: 0.80, blue: 1.0, opacity: 0.45),
                  Color(red: 1.0, green: 0.87, blue: 0.94, opacity: 0.15),
                  Color.clear,
                ],
                center: .center,
                startRadius: 10,
                endRadius: 80
              )
            )
            .frame(width: 150, height: 150)
            .shadow(color: Color(red: 0.87, green: 0.71, blue: 1.0, opacity: 0.35), radius: 24)

          appIcon
            .frame(width: 130, height: 130)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(
              RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white.opacity(0.65), lineWidth: 1.5)
            )
            .shadow(color: Color.black.opacity(0.08), radius: 14, y: 8)
        }
        .padding(.bottom, 48)

        VStack(spacing: 14) {
          if let errorMessage {
            Text(errorMessage)
              .font(.footnote)
              .foregroundColor(Color(red: 0.75, green: 0.22, blue: 0.17))
              .padding(.vertical, 8)
              .frame(maxWidth: .infinity)
              .background(Color(red: 0.75, green: 0.22, blue: 0.17, opacity: 0.08))
              .cornerRadius(10)
          }

          authField(
            icon: "person.fill",
            iconBg: Color(red: 0.99, green: 0.91, blue: 0.95),
            iconColor: Color(red: 0.91, green: 0.47, blue: 0.66),
            placeholder: "输入你的姓名",
            text: $name
          )

          authField(
            icon: "lock.fill",
            iconBg: Color(red: 0.86, green: 0.92, blue: 0.99),
            iconColor: Color(red: 0.38, green: 0.65, blue: 0.98),
            placeholder: mode == .register ? "设置登录密码" : "输入登录密码",
            text: $password,
            secure: true
          )

          Button(action: submit) {
            Text(mode == .register ? "立即注册" : "立即登录")
              .font(.system(size: 16, weight: .medium))
              .foregroundColor(.white)
              .frame(maxWidth: .infinity)
              .frame(height: 52)
              .background(
                LinearGradient(
                  colors: [
                    Color(red: 1.0, green: 0.87, blue: 0.94),
                    Color(red: 0.91, green: 0.80, blue: 1.0),
                    Color(red: 0.87, green: 0.71, blue: 1.0),
                  ],
                  startPoint: .leading,
                  endPoint: .trailing
                )
              )
              .cornerRadius(14)
              .shadow(color: Color.black.opacity(0.1), radius: 8, y: 6)
          }
          .padding(.top, 6)

          HStack {
            Rectangle().fill(Color(red: 0.90, green: 0.91, blue: 0.94)).frame(height: 1)
            Text("或").font(.caption).foregroundColor(Color(red: 0.60, green: 0.63, blue: 0.69))
            Rectangle().fill(Color(red: 0.90, green: 0.91, blue: 0.94)).frame(height: 1)
          }
          .padding(.top, 10)

          HStack(spacing: 4) {
            Text(mode == .register ? "已有账户？" : "没有账户？")
              .font(.subheadline)
              .foregroundColor(Color(red: 0.45, green: 0.43, blue: 0.47))
            Button(mode == .register ? "立即登录" : "立即注册") {
              mode = mode == .register ? .login : .register
              errorMessage = nil
            }
            .font(.subheadline.weight(.medium))
            .foregroundColor(Color(red: 0.79, green: 0.66, blue: 0.96))
          }
          .padding(.top, 4)
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 32)
        .background(
          RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(
              LinearGradient(
                colors: [
                  Color.white.opacity(0.8),
                  Color(red: 0.96, green: 0.94, blue: 1.0, opacity: 0.8),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
              )
            )
        )
        .overlay(
          RoundedRectangle(cornerRadius: 24, style: .continuous)
            .stroke(Color.white.opacity(0.5), lineWidth: 1.3)
        )
        .shadow(color: Color.black.opacity(0.1), radius: 16, y: 10)
        .padding(.horizontal, 20)

        Spacer()
      }
    }
  }

  @ViewBuilder
  private var appIcon: some View {
    MagicFaceBrandLogo(size: 130, cornerRadius: 28)
  }

  private func ambientBlob(
    color: Color,
    size: CGSize,
    offset: CGSize,
    blur: CGFloat = 64
  ) -> some View {
    Circle()
      .fill(color)
      .frame(width: size.width, height: size.height)
      .blur(radius: blur)
      .offset(x: offset.width, y: offset.height)
      .allowsHitTesting(false)
  }

  private func authField(
    icon: String,
    iconBg: Color,
    iconColor: Color,
    placeholder: String,
    text: Binding<String>,
    secure: Bool = false
  ) -> some View {
    HStack(spacing: 0) {
      ZStack {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
          .fill(iconBg)
          .frame(width: 36, height: 36)
        Image(systemName: icon)
          .font(.system(size: 14))
          .foregroundColor(iconColor)
      }
      .padding(.leading, 6)

      Group {
        if secure {
          SecureField(placeholder, text: text)
        } else {
          TextField(placeholder, text: text)
        }
      }
      .font(.system(size: 14))
      .padding(.horizontal, 12)
      .frame(height: 51)
    }
    .background(Color.white.opacity(0.55))
    .overlay(
      RoundedRectangle(cornerRadius: 14, style: .continuous)
        .stroke(Color(red: 0.91, green: 0.87, blue: 0.94), lineWidth: 1.3)
    )
    .cornerRadius(14)
  }

  private func submit() {
    let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else {
      errorMessage = "请输入姓名"
      return
    }
    guard password.count >= 6 else {
      errorMessage = "密码至少 6 位"
      return
    }

    let defaults = UserDefaults.standard
    let storedName = defaults.string(forKey: "magicface.userName")
    let storedId = defaults.string(forKey: "magicface.userId")

    switch mode {
    case .register:
      if storedName == trimmed {
        errorMessage = "该姓名已注册，请直接登录"
        return
      }
      let id = "ios-user-" + String(UUID().uuidString.prefix(8))
      defaults.set(trimmed, forKey: "magicface.userName")
      defaults.set(id, forKey: "magicface.userId")
      MagicFaceUserProfileStore.clear()
      userName = trimmed
      userId = id
      needsProfileSetup = true
    case .login:
      guard storedName == trimmed, let storedId else {
        errorMessage = "账户不存在，请先注册"
        return
      }
      userName = trimmed
      userId = storedId
      if MagicFaceUserProfileStore.isComplete {
        isAuthenticated = true
      } else {
        needsProfileSetup = true
      }
    }
    errorMessage = nil
  }
}

private extension Bundle {
  var iconImage: UIImage? {
    guard
      let icons = infoDictionary?["CFBundleIcons"] as? [String: Any],
      let primary = icons["CFBundlePrimaryIcon"] as? [String: Any],
      let files = primary["CFBundleIconFiles"] as? [String],
      let last = files.last
    else { return nil }
    return UIImage(named: last)
  }
}
