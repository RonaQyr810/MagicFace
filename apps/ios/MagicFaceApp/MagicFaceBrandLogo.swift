import SwiftUI

/// 立相品牌 Logo — 登录/注册等页面统一使用。
public struct MagicFaceBrandLogo: View {
  public var size: CGFloat
  public var cornerRadius: CGFloat

  public init(size: CGFloat = 130, cornerRadius: CGFloat = 28) {
    self.size = size
    self.cornerRadius = cornerRadius
  }

  public var body: some View {
    Group {
      if UIImage(named: "MagicFaceAppLogo") != nil {
        Image("MagicFaceAppLogo")
          .resizable()
          .scaledToFill()
      } else if let img = UIImage(named: "MagicFaceSplash") ?? loadBrandFallback() {
        Image(uiImage: img)
          .resizable()
          .scaledToFill()
      } else {
        Image(systemName: "face.smiling")
          .font(.system(size: size * 0.36))
          .foregroundColor(MagicFaceTheme.purple)
          .frame(maxWidth: .infinity, maxHeight: .infinity)
          .background(Color.white.opacity(0.5))
      }
    }
    .frame(width: size, height: size)
    .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    .shadow(color: Color.black.opacity(0.08), radius: 12, y: 6)
  }

  private func loadBrandFallback() -> UIImage? {
    let path = Bundle.main.path(forResource: "app-icon-1024", ofType: "png")
      ?? Bundle.main.path(forResource: "icon-1024", ofType: "png")
    guard let path else { return nil }
    return UIImage(contentsOfFile: path)
  }
}
