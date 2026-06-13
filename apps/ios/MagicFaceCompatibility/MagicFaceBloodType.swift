import Foundation

/// 血型性格 — 娱乐向参考，非医学结论。
public enum MagicFaceBloodType: String, Codable, CaseIterable, Identifiable, Sendable {
  case a = "A"
  case b = "B"
  case o = "O"
  case ab = "AB"

  public var id: String { rawValue }

  public var displayName: String { "\(rawValue)型" }

  public var title: String {
    switch self {
    case .a: return "认真细致型"
    case .b: return "自由创意型"
    case .o: return "自信领袖型"
    case .ab: return "理性多面型"
    }
  }

  public var summary: String {
    switch self {
    case .a:
      return "做事有条理、责任感强，注重细节与秩序，待人温和但内心有坚持。"
    case .b:
      return "思维活跃、不拘一格，乐观随性，善于在变化中找到灵感与乐趣。"
    case .o:
      return "目标感强、行动果断，有天然号召力，务实肯干，重视结果与效率。"
    case .ab:
      return "理性与感性并存，观察敏锐、见解独到，能在复杂局面中保持冷静判断。"
    }
  }

  public var traits: [String] {
    switch self {
    case .a: return ["细心", "耐心", "责任感", "完美主义"]
    case .b: return ["乐观", "创意", "随性", "好奇心"]
    case .o: return ["自信", "领导力", "务实", "目标感"]
    case .ab: return ["理性", "冷静", "独创", "多面性"]
    }
  }

  public var strengths: String {
    switch self {
    case .a: return "擅长规划与执行，值得信赖，能在细节处见真章。"
    case .b: return "适应力强，点子多，能为团队带来活力与新思路。"
    case .o: return "决断快、执行力强，善于带动他人朝目标前进。"
    case .ab: return "分析能力强，能兼顾逻辑与直觉，适合需要深度思考的角色。"
    }
  }

  public var cautions: String {
    switch self {
    case .a: return "有时过于追求完美，容易给自己或他人带来压力。"
    case .b: return "兴趣转移较快，需注意把灵感落地为持续行动。"
    case .o: return "直来直往，偶尔显得强势，可多倾听他人感受。"
    case .ab: return "内心层次丰富，有时显得疏离，宜主动表达真实想法。"
    }
  }

  public struct PersonalityReport: Sendable {
    public var bloodType: MagicFaceBloodType
    public var title: String
    public var summary: String
    public var traits: [String]
    public var strengths: String
    public var cautions: String
    public var faceBlend: String
  }

  public static func personalityReport(for bloodType: MagicFaceBloodType, faceShape: String? = nil) -> PersonalityReport {
    let blend: String = {
      guard let face = faceShape, !face.isEmpty else {
        return "结合您的面相特征，血型性格会在日常处事风格上形成独特底色。"
      }
      switch bloodType {
      case .a: return "您的 \(face) 与 A 型细致特质相呼应，外在亲和、内在有原则。"
      case .b: return "您的 \(face) 与 B 型自由特质相得益彰，外显灵动、内心不拘一格。"
      case .o: return "您的 \(face) 与 O 型果敢特质相互强化，气场稳、行动快。"
      case .ab: return "您的 \(face) 与 AB 型理性特质形成层次，外柔内刚、思虑周全。"
      }
    }()
    return PersonalityReport(
      bloodType: bloodType,
      title: bloodType.title,
      summary: bloodType.summary,
      traits: bloodType.traits,
      strengths: bloodType.strengths,
      cautions: bloodType.cautions,
      faceBlend: blend
    )
  }
}
