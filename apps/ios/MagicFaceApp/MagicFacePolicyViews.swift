import SwiftUI
import WebKit

enum MagicFacePolicyDocument: String, Identifiable {
  case userAgreement
  case privacyPolicy

  var id: String { rawValue }

  var title: String {
    switch self {
    case .userAgreement: return "用户协议"
    case .privacyPolicy: return "隐私政策"
    }
  }

  var htmlResourceName: String {
    switch self {
    case .userAgreement: return "user-agreement"
    case .privacyPolicy: return "privacy-policy"
    }
  }

  var fallbackURLString: String {
    switch self {
    case .userAgreement: return "https://yanjiusuo.worldsplats.com/user-agreement.html"
    case .privacyPolicy: return "https://yanjiusuo.worldsplats.com/privacy-policy.html"
    }
  }
}

private struct MagicFacePolicyWebView: UIViewRepresentable {
  let document: MagicFacePolicyDocument

  func makeUIView(context: Context) -> WKWebView {
    let webView = WKWebView()
    webView.navigationDelegate = context.coordinator
    webView.isOpaque = false
    webView.backgroundColor = .clear
    webView.scrollView.backgroundColor = .clear
    return webView
  }

  func updateUIView(_ webView: WKWebView, context: Context) {
    guard !context.coordinator.didStartLoad else { return }
    context.coordinator.didStartLoad = true
    context.coordinator.loadLocal(into: webView)
  }

  func makeCoordinator() -> Coordinator {
    Coordinator(document: document)
  }

  final class Coordinator: NSObject, WKNavigationDelegate {
    let document: MagicFacePolicyDocument
    var didStartLoad = false
    private var didAttemptNetworkFallback = false

    init(document: MagicFacePolicyDocument) {
      self.document = document
    }

    func loadLocal(into webView: WKWebView) {
      if let localURL = Bundle.main.url(forResource: document.htmlResourceName, withExtension: "html") {
        webView.loadFileURL(localURL, allowingReadAccessTo: localURL.deletingLastPathComponent())
      } else if let networkURL = URL(string: document.fallbackURLString) {
        webView.load(URLRequest(url: networkURL))
      }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
      fallbackToNetworkIfNeeded(webView: webView)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
      fallbackToNetworkIfNeeded(webView: webView)
    }

    private func fallbackToNetworkIfNeeded(webView: WKWebView) {
      guard !didAttemptNetworkFallback, let networkURL = URL(string: document.fallbackURLString) else { return }
      didAttemptNetworkFallback = true
      webView.load(URLRequest(url: networkURL))
    }
  }
}

struct MagicFacePolicyDocumentSheet: View {
  @Environment(\.dismiss) private var dismiss
  let document: MagicFacePolicyDocument

  var body: some View {
    NavigationView {
      ZStack {
        MagicFacePageBackground()
        MagicFacePolicyWebView(document: document)
      }
      .navigationTitle(document.title)
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .navigationBarLeading) {
          Button("关闭") { dismiss() }
            .foregroundColor(MagicFaceTheme.purple)
        }
      }
    }
    .navigationViewStyle(.stack)
  }
}

struct MagicFacePolicyConsentRow: View {
  @Binding var agreed: Bool
  var onOpenUserAgreement: () -> Void
  var onOpenPrivacyPolicy: () -> Void

  var body: some View {
    HStack(alignment: .center, spacing: 8) {
      Button { agreed.toggle() } label: {
        Image(systemName: agreed ? "checkmark.circle.fill" : "circle")
          .font(.system(size: 18))
          .foregroundColor(agreed ? MagicFaceTheme.purple : MagicFaceTheme.textMuted)
      }
      .buttonStyle(.plain)

      HStack(spacing: 0) {
        Text("我已阅读并同意 ")
          .foregroundColor(MagicFaceTheme.textSecondary)
        Button("《用户协议》", action: onOpenUserAgreement)
          .buttonStyle(.plain)
          .foregroundColor(MagicFaceTheme.purpleSoft)
        Text(" 和 ")
          .foregroundColor(MagicFaceTheme.textSecondary)
        Button("《隐私政策》", action: onOpenPrivacyPolicy)
          .buttonStyle(.plain)
          .foregroundColor(MagicFaceTheme.purpleSoft)
      }
      .font(.caption)
      .multilineTextAlignment(.leading)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }
}
