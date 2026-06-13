import SwiftUI

/// MagicFace 品牌标题 — 开屏 / 首页等品牌位复用。
struct MagicFaceBrandTitle: View {
  enum Style {
    case splash
    case header
    case compact

    var fontSize: CGFloat {
      switch self {
      case .splash: return 42
      case .header: return 30
      case .compact: return 24
      }
    }

    var tracking: CGFloat {
      switch self {
      case .splash: return 2
      case .header: return 1.5
      case .compact: return 1
      }
    }

    var showFlourish: Bool {
      switch self {
      case .splash: return true
      case .header: return false
      case .compact: return false
      }
    }

    var glowRadius: CGFloat {
      switch self {
      case .splash: return 14
      case .header: return 8
      case .compact: return 6
      }
    }
  }

  var style: Style

  init(_ style: Style = .splash) {
    self.style = style
  }

  private var titleGradient: LinearGradient { MagicFaceTheme.titleGradient }

  private var brandTitle: String { "MagicFace" }

  var body: some View {
    VStack(spacing: style == .splash ? 14 : 8) {
      if style.showFlourish {
        flourishLine
      }

      ZStack {
        Text(brandTitle)
          .font(brandFont)
          .tracking(style.tracking)
          .foregroundStyle(titleGradient.opacity(0.35))
          .blur(radius: style.glowRadius)

        Text(brandTitle)
          .font(brandFont)
          .tracking(style.tracking)
          .foregroundStyle(
            LinearGradient(
              colors: [
                Color.white.opacity(0.95),
                Color(red: 0.96, green: 0.90, blue: 1.0),
              ],
              startPoint: .top,
              endPoint: .center
            )
          )
          .mask(
            Text(brandTitle)
              .font(brandFont)
              .tracking(style.tracking)
          )
          .offset(y: -0.5)

        Text(brandTitle)
          .font(brandFont)
          .tracking(style.tracking)
          .foregroundStyle(titleGradient)
          .shadow(color: MagicFaceTheme.purpleDeep.opacity(0.25), radius: 10, y: 6)
          .shadow(color: Color.white.opacity(0.65), radius: 0, y: 1)
      }

      if style.showFlourish {
        flourishLine
          .opacity(0.85)
      }

      if style == .splash {
        Text("探索面相之美")
          .font(.system(size: 13, weight: .regular, design: .serif))
          .tracking(4)
          .foregroundColor(MagicFaceTheme.textMuted.opacity(0.85))
      }
    }
    .frame(maxWidth: .infinity, alignment: .center)
  }

  private var brandFont: Font {
    .system(size: style.fontSize, weight: .semibold, design: .rounded)
  }

  private var flourishLine: some View {
    HStack(spacing: 14) {
      Capsule()
        .fill(
          LinearGradient(
            colors: [
              Color.clear,
              Color(red: 0.78, green: 0.65, blue: 0.92, opacity: 0.15),
              Color(red: 0.72, green: 0.58, blue: 0.88, opacity: 0.55),
            ],
            startPoint: .leading,
            endPoint: .trailing
          )
        )
        .frame(width: style == .splash ? 56 : 40, height: 1)

      Image(systemName: "sparkle")
        .font(.system(size: style == .splash ? 10 : 8))
        .foregroundStyle(
          LinearGradient(
            colors: [
              Color(red: 0.82, green: 0.70, blue: 0.96),
              Color(red: 0.68, green: 0.52, blue: 0.86),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
          )
        )

      Capsule()
        .fill(
          LinearGradient(
            colors: [
              Color(red: 0.72, green: 0.58, blue: 0.88, opacity: 0.55),
              Color(red: 0.78, green: 0.65, blue: 0.92, opacity: 0.15),
              Color.clear,
            ],
            startPoint: .leading,
            endPoint: .trailing
          )
        )
        .frame(width: style == .splash ? 56 : 40, height: 1)
    }
  }
}
