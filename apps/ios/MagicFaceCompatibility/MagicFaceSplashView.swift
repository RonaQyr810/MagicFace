import SwiftUI

/// 立相开屏页 — 居中品牌视觉 + 底部动态 Loading。
public struct MagicFaceSplashView<Content: View>: View {
  @State private var showSplash = true
  @State private var progress: CGFloat = 0
  let splashDuration: TimeInterval
  let content: () -> Content

  public init(
    splashDuration: TimeInterval = 2.0,
    @ViewBuilder content: @escaping () -> Content
  ) {
    self.splashDuration = splashDuration
    self.content = content
  }

  public var body: some View {
    ZStack {
      content()
        .opacity(showSplash ? 0 : 1)

      if showSplash {
        splashLayer
          .transition(.opacity)
          .zIndex(1)
      }
    }
    .onAppear {
      withAnimation(.easeInOut(duration: splashDuration)) {
        progress = 1
      }
      DispatchQueue.main.asyncAfter(deadline: .now() + splashDuration) {
        withAnimation(.easeOut(duration: 0.45)) {
          showSplash = false
        }
      }
    }
  }

  private var splashLayer: some View {
    GeometryReader { geo in
      ZStack {
        splashBackground(in: geo.size)

        VStack(spacing: 0) {
          Spacer(minLength: geo.size.height * 0.10)

          splashHero(maxWidth: geo.size.width)

          MagicFaceBrandTitle(.splash)
            .padding(.top, 24)

          Spacer()

          MagicFaceSplashProgressBar(progress: progress)
            .frame(maxWidth: min(geo.size.width - 80, 300))
            .frame(maxWidth: .infinity)

          Spacer(minLength: max(geo.safeAreaInsets.bottom, 16) + 40)
        }
        .frame(width: geo.size.width, height: geo.size.height)
      }
    }
    .ignoresSafeArea()
  }

  @ViewBuilder
  private func splashBackground(in size: CGSize) -> some View {
    MagicFacePageBackground(includeOrbs: true)
  }

  @ViewBuilder
  private func splashHero(maxWidth: CGFloat) -> some View {
    let side = min(maxWidth * 0.48, 200)
    ZStack {
      Circle()
        .fill(
          RadialGradient(
            colors: [
              Color(red: 0.90, green: 0.80, blue: 0.98, opacity: 0.65),
              Color(red: 0.88, green: 0.76, blue: 0.95, opacity: 0.25),
              Color.clear,
            ],
            center: .center,
            startRadius: 8,
            endRadius: side * 0.72
          )
        )
        .frame(width: side * 1.35, height: side * 1.35)

      MagicFaceBrandLogo(size: side, cornerRadius: side * 0.22)
        .shadow(color: MagicFaceTheme.purpleDeep.opacity(0.18), radius: 18, y: 10)
    }
    .frame(maxWidth: .infinity, alignment: .center)
  }
}

/// 用于 `Bundle(for:)` 定位 SwiftPM / 嵌入 framework 资源。
private final class MagicFaceBundleToken {}

/// 立相 App 根视图：开屏 → 短信登录 → 完善资料 → 注册成功 → 主 Tab。
public struct MagicFaceAppRootView<Auth: MagicFaceCloudAuthProviding>: View {
  public var apiBaseURL: String
  @ObservedObject private var auth: Auth

  @State private var authMode: MagicFaceSmsAuthView<Auth>.Mode = .login
  @State private var needsProfileSetup: Bool
  @State private var showRegisterSuccess = false
  @State private var isInMainApp = false
  @State private var userProfile: MagicFaceUserProfile

  public init(apiBaseURL: String = MagicFaceAPIConfig.algoBaseURL, auth: Auth) {
    self.apiBaseURL = apiBaseURL
    self._auth = ObservedObject(wrappedValue: auth)
    let hasProfile = MagicFaceUserProfileStore.isComplete
    _needsProfileSetup = State(initialValue: !hasProfile && UserDefaults.standard.string(forKey: "magicface.userId") != nil)
    _isInMainApp = State(initialValue: hasProfile && UserDefaults.standard.string(forKey: "magicface.userId") != nil)
    _userProfile = State(initialValue: MagicFaceUserProfileStore.load() ?? MagicFaceUserProfile())
  }

  public var body: some View {
    MagicFaceSplashView {
      Group {
        if isInMainApp, currentUserId != nil {
          MagicFaceMainTabView(
            apiBaseURL: apiBaseURL,
            userId: currentUserId ?? "",
            userProfile: userProfile,
            onSignOut: {
              auth.signOut()
              withAnimation(.easeInOut(duration: 0.25)) {
                isInMainApp = false
                needsProfileSetup = false
                showRegisterSuccess = false
                authMode = .login
              }
            }
          )
        } else if showRegisterSuccess {
          MagicFaceRegisterSuccessView {
            showRegisterSuccess = false
            isInMainApp = true
          }
        } else if needsProfileSetup {
          MagicFaceProfileSetupView(
            onBack: { needsProfileSetup = false },
            onComplete: { profile in
              userProfile = profile
              needsProfileSetup = false
              showRegisterSuccess = true
              #if !MAGICFACE_DEMO_AUTH
              if let cloud = auth as? MagicFaceCloudAuthStore {
                Task { await cloud.syncProfileToCloud(profile) }
              }
              #endif
            }
          )
        } else {
          MagicFaceSmsAuthView(
            auth: auth,
            mode: authMode,
            onVerified: {
              if MagicFaceUserProfileStore.isComplete {
                userProfile = MagicFaceUserProfileStore.load() ?? userProfile
                isInMainApp = true
              } else {
                needsProfileSetup = true
              }
            },
            onToggleMode: {
              authMode = authMode == .login ? .register : .login
            }
          )
        }
      }
      .id("\(isInMainApp)-\(showRegisterSuccess)-\(needsProfileSetup)")
    }
  }

  private var currentUserId: String? {
    UserDefaults.standard.string(forKey: "magicface.userId")
  }
}

/// 便捷入口：本地演示认证（无云端）。
public struct MagicFaceAppRootViewDemo: View {
  public var apiBaseURL: String
  @StateObject private var auth = MagicFaceLocalAuthProvider()

  public init(apiBaseURL: String = MagicFaceAPIConfig.algoBaseURL) {
    self.apiBaseURL = apiBaseURL
  }

  public var body: some View {
    MagicFaceAppRootView(apiBaseURL: apiBaseURL, auth: auth)
  }
}
