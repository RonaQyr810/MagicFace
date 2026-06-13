import SwiftUI

/// 注册成功页 — 对齐 Figma「面相分析app」节点 73:17。
public struct MagicFaceRegisterSuccessView: View {
  public var onStart: () -> Void

  public init(onStart: @escaping () -> Void) {
    self.onStart = onStart
  }

  public var body: some View {
    ZStack {
      MagicFacePageBackground()

      VStack(spacing: 0) {
        Spacer()

        ZStack {
          Circle()
            .fill(
              RadialGradient(
                colors: [MagicFaceTheme.purpleLight.opacity(0.45), Color.clear],
                center: .center,
                startRadius: 20,
                endRadius: 90
              )
            )
            .frame(width: 164, height: 164)

          Circle()
            .fill(MagicFaceTheme.primaryButtonGradient)
            .frame(width: 140, height: 140)
            .shadow(color: MagicFaceTheme.purpleSoft.opacity(0.35), radius: 16, y: 8)
            .overlay {
              Image(systemName: "checkmark")
                .font(.system(size: 44, weight: .semibold))
                .foregroundColor(.white)
            }
        }
        .padding(.bottom, 32)

        Text("注册成功")
          .font(.system(size: 28, weight: .semibold))
          .foregroundColor(MagicFaceTheme.textPrimary)
          .padding(.bottom, 12)

        VStack(spacing: 0) {
          Text("欢迎加入，你的面相与分析之旅")
          Text("即将开启")
        }
        .font(.system(size: 15))
        .foregroundColor(MagicFaceTheme.textSecondary)
        .multilineTextAlignment(.center)
        .padding(.bottom, 40)

        Button(action: onStart) {
          Text("开始探索")
            .font(.system(size: 17, weight: .medium))
            .foregroundColor(.white)
            .frame(width: 240, height: 50)
            .background(MagicFaceTheme.primaryButtonGradient)
            .cornerRadius(14)
            .shadow(color: MagicFaceTheme.purpleDeep.opacity(0.12), radius: 8, y: 6)
        }

        Spacer()
        Spacer()
      }
      .padding(.horizontal, 20)
    }
  }
}
