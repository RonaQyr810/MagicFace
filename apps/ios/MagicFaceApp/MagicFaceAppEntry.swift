import SwiftUI

@main
struct MagicFaceAppEntry: App {
  private let apiBaseURL = MagicFaceAPIConfig.algoBaseURL

  var body: some Scene {
    WindowGroup {
      #if MAGICFACE_DEMO_AUTH
      MagicFaceAppRootViewDemo(apiBaseURL: apiBaseURL)
      #else
      MagicFaceAppRootViewCloud(apiBaseURL: apiBaseURL)
      #endif
    }
  }
}

#if !MAGICFACE_DEMO_AUTH
/// 云端短信认证入口（需先运行 scripts/link-cloud-auth.sh，并移除 MAGICFACE_DEMO_AUTH 编译标志）。
struct MagicFaceAppRootViewCloud: View {
  let apiBaseURL: String
  @StateObject private var auth = MagicFaceCloudAuthStore()

  var body: some View {
    MagicFaceAppRootView(apiBaseURL: apiBaseURL, auth: auth)
  }
}
#endif
