import SwiftUI
import UIKit

/// 立相设计令牌 — App 内统一紫粉渐变视觉。
enum MagicFaceTheme {
  // MARK: - Brand

  static let purple = Color(red: 0.61, green: 0.44, blue: 0.83)
  static let purpleLight = Color(red: 0.87, green: 0.71, blue: 1.0)
  static let purpleSoft = Color(red: 0.79, green: 0.66, blue: 0.96)
  static let purpleDeep = Color(red: 0.55, green: 0.38, blue: 0.72)
  static let pink = Color(red: 0.91, green: 0.47, blue: 0.66)
  static let pinkLight = Color(red: 1.0, green: 0.87, blue: 0.94)

  // MARK: - Surfaces

  static let lavenderBg = Color(red: 0.96, green: 0.94, blue: 1.0)
  static let surface = Color.white
  static let surfaceGlass = Color.white.opacity(0.55)
  static let surfaceCard = Color.white.opacity(0.92)
  static let border = Color(red: 0.91, green: 0.87, blue: 0.94)

  // MARK: - Text

  static let textPrimary = Color(red: 0.11, green: 0.11, blue: 0.12)
  static let textSecondary = Color(red: 0.45, green: 0.43, blue: 0.47)
  static let textMuted = Color(red: 0.55, green: 0.50, blue: 0.60)
  static let textCaption = Color(red: 0.60, green: 0.63, blue: 0.69)
  static let error = Color(red: 0.75, green: 0.22, blue: 0.17)

  // MARK: - Field icons

  static let fieldIconBgPhone = Color(red: 0.99, green: 0.91, blue: 0.95)
  static let fieldIconBgCode = Color(red: 0.96, green: 0.90, blue: 1.0)
  static let fieldIconColorPhone = pink
  static let fieldIconColorCode = purple

  // MARK: - Gradients

  static var brandGradient: LinearGradient {
    LinearGradient(
      colors: [pinkLight, purpleLight],
      startPoint: .leading,
      endPoint: .trailing
    )
  }

  static var primaryButtonGradient: LinearGradient {
    LinearGradient(
      colors: [pinkLight, Color(red: 0.91, green: 0.80, blue: 1.0), purpleLight],
      startPoint: .leading,
      endPoint: .trailing
    )
  }

  /// 全 App 统一页面背景渐变（开屏 / 首页 / 登录 / Tab 等）。
  static var pageBackground: LinearGradient {
    LinearGradient(
      colors: [
        Color(red: 0.91, green: 0.84, blue: 0.98),
        Color(red: 0.97, green: 0.94, blue: 1.0),
        Color(red: 0.95, green: 0.88, blue: 0.92),
      ],
      startPoint: .topLeading,
      endPoint: .bottomTrailing
    )
  }

  static var splashGradient: LinearGradient { pageBackground }

  static var authCardGradient: LinearGradient {
    LinearGradient(
      colors: [surface.opacity(0.85), lavenderBg.opacity(0.85)],
      startPoint: .topLeading,
      endPoint: .bottomTrailing
    )
  }

  static var progressFill: LinearGradient {
    LinearGradient(
      colors: [
        Color(red: 0.72, green: 0.80, blue: 0.96),
        Color(red: 0.88, green: 0.91, blue: 0.98),
        Color(red: 0.95, green: 0.96, blue: 1.0),
      ],
      startPoint: .leading,
      endPoint: .trailing
    )
  }

  static var titleGradient: LinearGradient {
    LinearGradient(
      colors: [
        Color(red: 0.58, green: 0.42, blue: 0.78),
        Color(red: 0.78, green: 0.62, blue: 0.92),
        Color(red: 0.92, green: 0.78, blue: 0.96),
        Color(red: 0.70, green: 0.55, blue: 0.86),
      ],
      startPoint: .topLeading,
      endPoint: .bottomTrailing
    )
  }
}

// MARK: - Page background

/// 统一页面背景：渐变 + 柔光斑。
struct MagicFacePageBackground: View {
  var includeOrbs: Bool = true

  var body: some View {
    ZStack {
      MagicFaceTheme.pageBackground
      if includeOrbs {
        MagicFaceAmbientOrbs()
      }
    }
    .ignoresSafeArea()
  }
}

struct MagicFaceAmbientOrbs: View {
  var body: some View {
    ZStack {
      ambientBlob(
        color: Color(red: 0.82, green: 0.65, blue: 0.99, opacity: 0.28),
        size: 380,
        offset: CGSize(width: -40, height: -120),
        blur: 60
      )
      ambientBlob(
        color: Color(red: 0.99, green: 0.65, blue: 0.84, opacity: 0.18),
        size: 220,
        offset: CGSize(width: -50, height: 220),
        blur: 38
      )
      ambientBlob(
        color: Color(red: 0.84, green: 0.72, blue: 0.96, opacity: 0.22),
        size: 280,
        offset: CGSize(width: 110, height: 40),
        blur: 44
      )
    }
    .allowsHitTesting(false)
  }

  private func ambientBlob(color: Color, size: CGFloat, offset: CGSize, blur: CGFloat) -> some View {
    Circle()
      .fill(color)
      .frame(width: size, height: size)
      .blur(radius: blur)
      .offset(x: offset.width, y: offset.height)
  }
}

// MARK: - Button styles

struct MagicFacePrimaryButtonStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.system(size: 16, weight: .medium))
      .foregroundColor(.white)
      .frame(maxWidth: .infinity)
      .padding(.vertical, 14)
      .background(MagicFaceTheme.primaryButtonGradient)
      .cornerRadius(14)
      .opacity(configuration.isPressed ? 0.85 : 1)
  }
}

struct MagicFaceSecondaryButtonStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.footnote)
      .foregroundColor(MagicFaceTheme.purple)
      .opacity(configuration.isPressed ? 0.7 : 1)
  }
}

// MARK: - Card

struct MagicFaceCardModifier: ViewModifier {
  func body(content: Content) -> some View {
    content
      .padding(16)
      .background(MagicFaceTheme.surface)
      .cornerRadius(16)
      .shadow(color: MagicFaceTheme.purpleDeep.opacity(0.08), radius: 10, y: 4)
  }
}

enum MagicFaceKeyboard {
  static func dismiss() {
    UIApplication.shared.sendAction(
      #selector(UIResponder.resignFirstResponder),
      to: nil, from: nil, for: nil
    )
  }
}

extension View {
  func magicFaceCard() -> some View { modifier(MagicFaceCardModifier()) }

  func magicFacePageBackground(includeOrbs: Bool = true) -> some View {
    background(MagicFacePageBackground(includeOrbs: includeOrbs))
  }

  @ViewBuilder
  func magicFaceFormBackground() -> some View {
    if #available(iOS 16.0, *) {
      scrollContentBackground(.hidden)
    }
    self
      .background(MagicFaceTheme.pageBackground.ignoresSafeArea())
  }

  /// 数字键盘没有系统「完成」键，在键盘上方提供收起按钮。
  func magicFaceKeyboardDismissToolbar() -> some View {
    toolbar {
      ToolbarItemGroup(placement: .keyboard) {
        Spacer()
        Button("完成") { MagicFaceKeyboard.dismiss() }
          .font(.body.weight(.medium))
          .foregroundColor(MagicFaceTheme.purple)
      }
    }
  }
}

// MARK: - Auth field

struct MagicFaceAuthField: View {
  let icon: String
  let iconBg: Color
  let iconColor: Color
  let placeholder: String
  @Binding var text: String
  var keyboard: UIKeyboardType = .default
  var textContentType: UITextContentType? = nil

  var body: some View {
    HStack(spacing: 0) {
      ZStack {
        RoundedRectangle(cornerRadius: 14).fill(iconBg).frame(width: 36, height: 36)
        Image(systemName: icon).font(.system(size: 14)).foregroundColor(iconColor)
      }
      .padding(.leading, 6)
      TextField(placeholder, text: $text)
        .textContentType(textContentType)
        .keyboardType(keyboard)
        .textInputAutocapitalization(.never)
        .autocorrectionDisabled()
        .font(.system(size: 14))
        .foregroundColor(MagicFaceTheme.textPrimary)
        .padding(.horizontal, 12)
        .frame(height: 51)
    }
    .background(MagicFaceTheme.surfaceGlass)
    .overlay(RoundedRectangle(cornerRadius: 14).stroke(MagicFaceTheme.border, lineWidth: 1.3))
    .cornerRadius(14)
  }
}
