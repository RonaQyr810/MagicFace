import SwiftUI

/// 开屏页底部动态进度条 — 水平居中。
struct MagicFaceSplashProgressBar: View {
  var progress: CGFloat

  var body: some View {
    VStack(spacing: 10) {
      Text("Loading...")
        .font(.system(size: 13, weight: .regular))
        .foregroundColor(MagicFaceTheme.textMuted)
        .frame(maxWidth: .infinity, alignment: .center)

      GeometryReader { geo in
        ZStack(alignment: .leading) {
          Capsule()
            .fill(MagicFaceTheme.surfaceGlass)
            .overlay(Capsule().stroke(Color.white.opacity(0.35), lineWidth: 0.5))

          Capsule()
            .fill(MagicFaceTheme.progressFill)
            .frame(width: max(geo.size.width * min(max(progress, 0), 1), 6))
            .shadow(color: Color.white.opacity(0.6), radius: 2, y: 0)
        }
      }
      .frame(height: 7)
    }
    .padding(.horizontal, 24)
  }
}
