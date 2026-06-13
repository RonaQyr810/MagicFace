import Foundation

/// 立相适配引擎 — Swift 端，与 Python face-core 算法对齐。
/// 可独立使用或与 HGFaceBeautyProportionAnalysis 输出结合。
public enum MagicFaceCompatibilityEngine {

  // MARK: - Types

  public enum FaceShapeDim: String, Codable, Sendable {
    case A, B, C
  }

  public enum BrowEyeDim: String, Codable, Sendable {
    case strongBrow_softEye
    case softBrow_sharpEye
    case bothSoft
  }

  public enum NoseEarDim: String, Codable, Sendable {
    case noseStrong, earStrong, balanced
  }

  public enum LipChinDim: String, Codable, Sendable {
    case lipStrong, chinStrong, balanced
  }

  public struct FaceDimensions: Codable, Sendable {
    public var faceShape: FaceShapeDim
    public var browEye: BrowEyeDim
    public var noseEar: NoseEarDim
    public var lipChin: LipChinDim
  }

  public struct FaceMetrics: Codable, Sendable {
    public var faceRatio: Double
    public var jawAngle: Double
    public var courtRatios: [Double]
    public var eyeSegmentRatios: [Double]
    public var templeCheekJaw: [Double]
    public var browSlope: Double
    public var eyeWidthRatio: Double
    public var philtrumRatio: Double
    public var lipThicknessRatio: Double
    public var innerEyeDistanceRatio: Double
    public var browEyeDistanceRatio: Double
    public var faceShapeName: String
    public var activeTraits: [String]
    public var noseProminence: Double
  }

  public struct FaceProfile: Codable, Sendable {
    public var userId: String
    public var metrics: FaceMetrics
    public var dimensions: FaceDimensions
    public var source: String
  }

  public struct CompatibilityReport: Codable, Sendable {
    public var chemistry: String
    public var energyFlow: String
    public var goldenMoments: String
    public var stormMoments: String
    public var advice: String
  }

  public struct CompatibilityResult: Codable, Sendable {
    public var overallScore: Double
    public var complementScore: Double
    public var resonanceScore: Double
    public var anchorScore: Double
    public var archetype: String
    public var report: CompatibilityReport
  }

  // MARK: - Thresholds (mirror thresholds.json)

  private static let complementWeight = 0.3
  private static let resonanceWeight = 0.2
  private static let anchorWeight = 0.5

  // MARK: - Classification

  public static func classifyDimensions(metrics: FaceMetrics) -> FaceDimensions {
    let faceShape: FaceShapeDim = {
      switch metrics.faceShapeName {
      case "圆脸", "鹅蛋脸": return .A
      case "方脸": return .B
      case "长脸", "心形脸": return .C
      default:
        if metrics.jawAngle < 130 { return .B }
        if metrics.faceRatio >= 1.1 { return .C }
        return .A
      }
    }()

    let browStrong = abs(metrics.browSlope) > 0.05
    let eyeSharp = metrics.eyeWidthRatio > 0.18
    let eyeSoft = metrics.eyeWidthRatio < 0.10
    let browEye: BrowEyeDim = {
      if browStrong && eyeSoft { return .strongBrow_softEye }
      if !browStrong && eyeSharp { return .softBrow_sharpEye }
      return .bothSoft
    }()

    let noseEar: NoseEarDim = metrics.noseProminence > 0.04 ? .noseStrong : .balanced

    let lipChin: LipChinDim = {
      if metrics.lipThicknessRatio > 0.05 { return .lipStrong }
      if metrics.lipThicknessRatio < 0.02 && metrics.jawAngle < 130 { return .chinStrong }
      return .balanced
    }()

    return FaceDimensions(
      faceShape: faceShape, browEye: browEye, noseEar: noseEar, lipChin: lipChin)
  }

  // MARK: - Compatibility

  public static func computeCompatibility(
    profileA: FaceProfile, profileB: FaceProfile
  ) -> CompatibilityResult {
    let comp = complementScore(profileA.dimensions, profileB.dimensions)
    let res = resonanceScore(profileA.metrics, profileB.metrics)
    let anc = anchorScore(profileA.dimensions, profileB.dimensions)
    let overall = comp * complementWeight + res * resonanceWeight + anc * anchorWeight
    let archetype = detectArchetype(
      da: profileA.dimensions, db: profileB.dimensions,
      ma: profileA.metrics, mb: profileB.metrics, resonance: res)
    let report = buildReport(
      archetype: archetype, shapeA: profileA.metrics.faceShapeName,
      shapeB: profileB.metrics.faceShapeName)
    return CompatibilityResult(
      overallScore: overall, complementScore: comp, resonanceScore: res,
      anchorScore: anc, archetype: archetype, report: report)
  }

  private static func complementScore(_ a: FaceDimensions, _ b: FaceDimensions) -> Double {
    let fs = faceShapeComplement(a.faceShape, b.faceShape)
    let be = browEyeComplement(a.browEye, b.browEye)
    let lc = lipChinComplement(a.lipChin, b.lipChin)
    return (fs + be + lc) / 3.0 * 100
  }

  private static func faceShapeComplement(_ a: FaceShapeDim, _ b: FaceShapeDim) -> Double {
    if a == .A && b == .B { return 1.0 }
    if a == .A && b == .C { return 0.9 }
    if a == .B && b == .C { return 0.85 }
    if a == b { return a == .B ? 0.4 : 0.35 }
    if a == .B && b == .A { return 1.0 }
    if a == .C && b == .A { return 0.9 }
    if a == .C && b == .B { return 0.85 }
    return 0.5
  }

  private static func browEyeComplement(_ a: BrowEyeDim, _ b: BrowEyeDim) -> Double {
    if a == .strongBrow_softEye && b == .softBrow_sharpEye { return 1.0 }
    if a == .softBrow_sharpEye && b == .strongBrow_softEye { return 1.0 }
    if a == b { return 0.4 }
    return 0.6
  }

  private static func lipChinComplement(_ a: LipChinDim, _ b: LipChinDim) -> Double {
    if a == .lipStrong && b == .chinStrong { return 1.0 }
    if a == .chinStrong && b == .lipStrong { return 1.0 }
    if a == b { return 0.45 }
    return 0.55
  }

  private static func resonanceScore(_ a: FaceMetrics, _ b: FaceMetrics) -> Double {
    let va = vector(from: a)
    let vb = vector(from: b)
    return cosineSimilarity(va, vb) * 100
  }

  private static func vector(from m: FaceMetrics) -> [Double] {
    m.courtRatios + m.eyeSegmentRatios + m.templeCheekJaw
      + [m.faceRatio, m.jawAngle / 180, m.browSlope, m.eyeWidthRatio,
         m.philtrumRatio, m.lipThicknessRatio, m.innerEyeDistanceRatio, m.browEyeDistanceRatio]
  }

  private static func cosineSimilarity(_ v1: [Double], _ v2: [Double]) -> Double {
    guard v1.count == v2.count, !v1.isEmpty else { return 0 }
    let dot = zip(v1, v2).map(*).reduce(0, +)
    let mag1 = sqrt(v1.map { $0 * $0 }.reduce(0, +))
    let mag2 = sqrt(v2.map { $0 * $0 }.reduce(0, +))
    guard mag1 > 1e-9, mag2 > 1e-9 else { return 0 }
    return max(0, min(1, dot / (mag1 * mag2)))
  }

  private static func anchorScore(_ a: FaceDimensions, _ b: FaceDimensions) -> Double {
    var matches = 0
    if a.faceShape == b.faceShape { matches += 1 }
    if a.noseEar == b.noseEar { matches += 1 }
    if a.lipChin == b.lipChin { matches += 1 }
    if a.browEye == b.browEye { matches += 1 }
    return Double(matches) / 4.0 * 100
  }

  private static func detectArchetype(
    da: FaceDimensions, db: FaceDimensions,
    ma: FaceMetrics, mb: FaceMetrics, resonance: Double
  ) -> String {
    if da.faceShape == .B && db.faceShape == .B { return "powerDuel" }
    if resonance > 80 && da.faceShape == db.faceShape { return "twinFlame" }
    let shapes: Set<FaceShapeDim> = [da.faceShape, db.faceShape]
    if shapes.contains(.A) && (shapes.contains(.B) || shapes.contains(.C)) { return "yinYang" }
    if resonance > 65 { return "twinFlame" }
    return "yinYang"
  }

  private static func buildReport(archetype: String, shapeA: String, shapeB: String) -> CompatibilityReport {
    switch archetype {
    case "powerDuel":
      return CompatibilityReport(
        chemistry: "强强博弈型：双方骨量感重，\(shapeA) 配 \(shapeB)。",
        energyFlow: "双方输出【执行力、领地意识】，互相欣赏对方的狠劲。",
        goldenMoments: "目标一致时无坚不摧，能成为彼此最坚实的后盾。",
        stormMoments: "理念不合时演变成尊严拉锯战，情感易在硬碰硬中消耗。",
        advice: "划疆而治：在生活、事业、财务等领域明确角色分工。")
    case "twinFlame":
      return CompatibilityReport(
        chemistry: "双生火焰型：\(shapeA) 与 \(shapeB) 神韵比例高度一致。",
        energyFlow: "爱对方如同爱自己，沟通成本极低。",
        goldenMoments: "一个眼神就能传情达意，极致熟悉感带来安全感。",
        stormMoments: "缺陷共振：双方缺点相似，缺乏互补力量。",
        advice: "引入外部视角：建立异质性人际网络，刻意制造新鲜感。")
    default:
      return CompatibilityReport(
        chemistry: "阴阳咬合型：\(shapeA) 的情感供给与 \(shapeB) 的理智分析互补。",
        energyFlow: "\(shapeA) 输出【热度】→ \(shapeB)；\(shapeB) 输出【骨架】→ \(shapeA)。",
        goldenMoments: "一方给予包容，另一方获得难得的松弛感。",
        stormMoments: "追与逃模式：情感需求错位，一方加倍付出，另一方后退。",
        advice: "翻译爱的语言：冷静不是不爱；简短肯定效能远胜逻辑方案。")
    }
  }
}

#if canImport(huaga_scan3d)
import huaga_scan3d

extension MagicFaceCompatibilityEngine {
  /// 从 HGFaceBeautyProportionAnalysis 输出构建 FaceMetrics。
  public static func metrics(
    from output: HGFaceBeautyProportionAnalysis.Output,
    geometry: HGFaceBeautyProportionAnalysis.GuideGeometry?
  ) -> FaceMetrics {
    let courts = output.courts
    let eyes = output.eyes
    let geo = geometry
    let templeCheekJaw: [Double] = {
      guard let measurements = geo?.measurements else { return [1, 1, 1] }
      let temple = measurements.first { $0.id == "temple" }?.value ?? 1
      let cheek = measurements.first { $0.id == "cheek" }?.value ?? 1
      let jaw = measurements.first { $0.id == "jaw" }?.value ?? 1
      let base = max(cheek, 0.001)
      return [temple / base, 1.0, jaw / base]
    }()
    let faceRatio: Double = {
      guard courts.count >= 3 else { return 1.0 }
      let h = courts.reduce(0, +)
      return h > 0 ? 1.2 : 1.0
    }()
    return FaceMetrics(
      faceRatio: faceRatio,
      jawAngle: 140,
      courtRatios: courts,
      eyeSegmentRatios: eyes.count >= 5 ? eyes : [0.2, 0.2, 0.2, 0.2, 0.2],
      templeCheekJaw: templeCheekJaw,
      browSlope: 0,
      eyeWidthRatio: eyes.count >= 5 ? eyes[1] + eyes[3] : 0.15,
      philtrumRatio: geo.map { Double($0.courtMiddleRatio) * 0.3 } ?? 0.08,
      lipThicknessRatio: 0.04,
      innerEyeDistanceRatio: eyes.count >= 5 ? eyes[2] : 0.2,
      browEyeDistanceRatio: geo.map { Double($0.courtUpperRatio) } ?? 0.33,
      faceShapeName: geo?.faceShapeName ?? "鹅蛋脸",
      activeTraits: [],
      noseProminence: 0.03
    )
  }

  public static func profile(
    userId: String,
    from output: HGFaceBeautyProportionAnalysis.Output
  ) -> FaceProfile {
    let metrics = Self.metrics(from: output, geometry: output.geometry)
    return FaceProfile(
      userId: userId,
      metrics: metrics,
      dimensions: classifyDimensions(metrics: metrics),
      source: "photo"
    )
  }
}
#endif
