import SwiftUI

/// 在扫描照片上绘制 landmark 标注点位与区域标签。
public struct MagicFaceAnnotatedImageView: View {
  let image: UIImage
  let regions: [AnnotationRegion]
  let title: String

  public init(image: UIImage, regions: [AnnotationRegion], title: String) {
    self.image = image
    self.regions = regions
    self.title = title
  }

  public var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(title)
        .font(.subheadline.weight(.semibold))
        .foregroundColor(MagicFaceTheme.textPrimary)

      GeometryReader { geo in
        let fitted = aspectFitSize(image: image, in: geo.size)
        ZStack(alignment: .topLeading) {
          Image(uiImage: image)
            .resizable()
            .scaledToFit()
            .frame(width: fitted.width, height: fitted.height)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

          Canvas { context, _ in
            for region in regions {
              let color = Color(hex: region.color) ?? MagicFaceTheme.purple
              let pts = region.points.map {
                CGPoint(x: $0.x * fitted.width, y: $0.y * fitted.height)
              }

              if region.draw == "polyline", pts.count >= 2 {
                var path = Path()
                path.move(to: pts[0])
                for pt in pts.dropFirst() {
                  path.addLine(to: pt)
                }
                let lineWidth: CGFloat = region.id == "face_contour" ? 2 : 1.5
                context.stroke(path, with: .color(color), lineWidth: lineWidth)
              }

              let dotRadius: CGFloat = region.id == "face_contour" ? 2.5 : 3.5
              for pt in pts {
                let rect = CGRect(x: pt.x - dotRadius, y: pt.y - dotRadius,
                                  width: dotRadius * 2, height: dotRadius * 2)
                context.fill(Path(ellipseIn: rect), with: .color(color))
                context.stroke(
                  Path(ellipseIn: rect.insetBy(dx: -1, dy: -1)),
                  with: .color(.white.opacity(0.9)),
                  lineWidth: 1
                )
              }

              let anchor = labelAnchor(for: region, fitted: fitted)
              let label = Text(region.label)
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(.white)
              context.draw(label, at: anchor, anchor: .bottom)
            }
          }
          .frame(width: fitted.width, height: fitted.height)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
      }
      .frame(height: 260)
    }
    .magicFaceCard()
  }

  private func labelAnchor(for region: AnnotationRegion, fitted: CGSize) -> CGPoint {
    let c = region.centroid ?? region.points.first ?? AnnotationPoint(x: 0.5, y: 0.5)
    return CGPoint(x: c.x * fitted.width, y: max(8, c.y * fitted.height - 6))
  }

  private func aspectFitSize(image: UIImage, in container: CGSize) -> CGSize {
    let ratio = image.size.width / max(image.size.height, 1)
    let w = min(container.width, container.height * ratio)
    let h = w / ratio
    return CGSize(width: w, height: h)
  }
}

public struct AnnotationRegion: Identifiable {
  public let id: String
  public let label: String
  public let color: String
  public let draw: String?
  public let points: [AnnotationPoint]
  public let centroid: AnnotationPoint?

  public init(
    id: String,
    label: String,
    color: String,
    points: [AnnotationPoint],
    draw: String? = nil,
    centroid: AnnotationPoint? = nil
  ) {
    self.id = id
    self.label = label
    self.color = color
    self.draw = draw
    self.points = points
    self.centroid = centroid
  }
}

public struct AnnotationPoint {
  public let x: Double
  public let y: Double

  public init(x: Double, y: Double) {
    self.x = x
    self.y = y
  }
}

private extension Color {
  init?(hex: String) {
    var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
    if s.hasPrefix("#") { s.removeFirst() }
    guard s.count == 6, let value = Int(s, radix: 16) else { return nil }
    let r = Double((value >> 16) & 0xFF) / 255
    let g = Double((value >> 8) & 0xFF) / 255
    let b = Double(value & 0xFF) / 255
    self.init(red: r, green: g, blue: b)
  }
}
