import Foundation

/// 关系分析 — 基于出生日期/时间/时区的娱乐向参考（非天文精确计算）。
public enum MagicFaceAstroEngine {

  public enum Constellation: String, CaseIterable, Identifiable, Codable {
    case baiyang, jinniu, shuangzi, juxie, shizi, chunv
    case tiancheng, tianxie, sheshou, mojie, shuiping, shuangyu

    public var id: String { rawValue }

    public var displayName: String {
      switch self {
      case .baiyang: return "白羊座"
      case .jinniu: return "金牛座"
      case .shuangzi: return "双子座"
      case .juxie: return "巨蟹座"
      case .shizi: return "狮子座"
      case .chunv: return "处女座"
      case .tiancheng: return "天秤座"
      case .tianxie: return "天蝎座"
      case .sheshou: return "射手座"
      case .mojie: return "摩羯座"
      case .shuiping: return "水瓶座"
      case .shuangyu: return "双鱼座"
      }
    }
  }

  public enum RelationTier: String, Codable {
    case harmony, balance, tension, mystery

    public var label: String {
      switch self {
      case .harmony: return "和谐共振"
      case .balance: return "互补平衡"
      case .tension: return "张力成长"
      case .mystery: return "神秘吸引"
      }
    }
  }

  public struct RelationResult: Codable, Sendable {
    public var selfSign: Constellation
    public var partnerSign: Constellation
    public var tier: RelationTier
    public var score: Int
    public var summary: String
    public var advice: String
  }

  public static func constellation(for date: Date, calendar: Calendar = .current) -> Constellation {
    let c = calendar.dateComponents([.month, .day], from: date)
    let m = c.month ?? 1
    let d = c.day ?? 1
    switch (m, d) {
    case (3, 21...31), (4, 1...19): return .baiyang
    case (4, 20...30), (5, 1...20): return .jinniu
    case (5, 21...31), (6, 1...20): return .shuangzi
    case (6, 21...30), (7, 1...22): return .juxie
    case (7, 23...31), (8, 1...22): return .shizi
    case (8, 23...31), (9, 1...22): return .chunv
    case (9, 23...30), (10, 1...22): return .tiancheng
    case (10, 23...31), (11, 1...21): return .tianxie
    case (11, 22...30), (12, 1...21): return .sheshou
    case (12, 22...31), (1, 1...19): return .mojie
    case (1, 20...31), (2, 1...18): return .shuiping
    default: return .shuangyu
    }
  }

  public static func relation(
    selfBirth: Date,
    partnerBirth: Date? = nil,
    selfMBTI: String? = nil,
    partnerMBTI: String? = nil,
    partnerSign: Constellation? = nil,
    selfSign: Constellation? = nil
  ) -> RelationResult? {
    let a = selfSign ?? constellation(for: selfBirth)
    guard let b = partnerSign ?? partnerBirth.map({ constellation(for: $0) }) else { return nil }
    let elementA = element(of: a)
    let elementB = element(of: b)
    let base = baseScore(elementA: elementA, elementB: elementB, signA: a, signB: b)
    let mbtiBonus = mbtiAffinity(selfMBTI, partnerMBTI)
    let score = min(99, max(42, base + mbtiBonus))
    let tier = tier(for: score)
    return RelationResult(
      selfSign: a,
      partnerSign: b,
      tier: tier,
      score: score,
      summary: "\(a.displayName) × \(b.displayName)：\(tier.label)。元素 \(elementA.label) 与 \(elementB.label) 的互动，为关系注入\(tier == .harmony ? "稳定默契" : tier == .balance ? "互补能量" : "成长张力")。",
      advice: advice(for: tier, mbtiBonus: mbtiBonus)
    )
  }

  /// 基于双方已填写的星座、生肖、MBTI、血型、八字等维度综合关系参考。
  public static func relationFromAvailable(
    selfInput: MagicFacePersonalProfileAnalysis.AstroProfileInput,
    selfBazi: MagicFaceAPIClient.BaziResponse?,
    partnerInput: MagicFacePersonalProfileAnalysis.AstroProfileInput,
    partnerBazi: MagicFaceAPIClient.BaziResponse?
  ) -> RelationResult? {
    guard partnerInput.hasAnyField else { return nil }

    let selfSign = selfInput.effectiveConstellation(bazi: selfBazi)
    let partnerSign = partnerInput.effectiveConstellation(bazi: partnerBazi)
    let selfMBTI = normalizedMBTI(selfInput.mbti)
    let partnerMBTI = normalizedMBTI(partnerInput.mbti)
    let selfZodiac = selfInput.effectiveZodiac(bazi: selfBazi)
    let partnerZodiac = partnerInput.effectiveZodiac(bazi: partnerBazi)

    var score = 58
    var summaryParts: [String] = []
    var usedDimensions: [String] = []

    if let a = selfSign, let b = partnerSign {
      let elementA = element(of: a)
      let elementB = element(of: b)
      score = baseScore(elementA: elementA, elementB: elementB, signA: a, signB: b)
      summaryParts.append("\(a.displayName) × \(b.displayName) 星座，\(elementA.label)象与 \(elementB.label)象互动")
      usedDimensions.append("星座")
    }

    let mbtiBonus = mbtiAffinity(selfMBTI, partnerMBTI)
    if mbtiBonus > 0 {
      score += mbtiBonus
      summaryParts.append("MBTI \(selfMBTI!) 与 \(partnerMBTI!) 认知风格呼应")
      usedDimensions.append("MBTI")
    }

    if let sz = selfZodiac, let pz = partnerZodiac {
      let zodiacBonus = zodiacAffinity(sz, pz)
      score += zodiacBonus
      summaryParts.append("生肖属\(sz)与属\(pz)\(zodiacBonus >= 3 ? "气质相近" : "形成互补")")
      usedDimensions.append("生肖")
    }

    if let sb = selfBazi, let pb = partnerBazi {
      var baziBonus = 0
      if sb.dayMasterWuxing != pb.dayMasterWuxing { baziBonus = 5 }
      else if sb.dayMaster != pb.dayMaster { baziBonus = 2 }
      score += baziBonus
      if baziBonus > 0 {
        summaryParts.append("八字日主五行\(baziBonus >= 5 ? "互补" : "有区分")")
        usedDimensions.append("八字")
      }
    }

    if let sb = selfInput.bloodType, let pb = partnerInput.bloodType {
      let bloodBonus = sb == pb ? 3 : 1
      score += bloodBonus
      summaryParts.append("\(sb.displayName)与\(pb.displayName)血型\(sb == pb ? "节奏相近" : "互相补位")")
      usedDimensions.append("血型")
    }

    guard !usedDimensions.isEmpty else { return nil }

    score = min(99, max(42, score))
    let tier = tier(for: score)
    let displaySelfSign = selfSign ?? constellation(for: selfInput.birthDate ?? Date())
    let displayPartnerSign = partnerSign ?? displaySelfSign

    return RelationResult(
      selfSign: displaySelfSign,
      partnerSign: displayPartnerSign,
      tier: tier,
      score: score,
      summary: summaryParts.joined(separator: "；") + "。综合\(usedDimensions.joined(separator: "、"))，\(tier.label)。",
      advice: advice(for: tier, mbtiBonus: mbtiBonus, dimensions: usedDimensions)
    )
  }

  private static func tier(for score: Int) -> RelationTier {
    if score >= 82 { return .harmony }
    if score >= 68 { return .balance }
    if score >= 55 { return .tension }
    return .mystery
  }

  private static func normalizedMBTI(_ raw: String?) -> String? {
    let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    guard let trimmed, trimmed.count == 4 else { return nil }
    return trimmed
  }

  private static func zodiacAffinity(_ a: String, _ b: String) -> Int {
    if a == b { return 4 }
    let harmonious: [[String]] = [
      ["鼠", "龙", "猴"], ["牛", "蛇", "鸡"], ["虎", "马", "狗"], ["兔", "羊", "猪"],
    ]
    if harmonious.contains(where: { $0.contains(a) && $0.contains(b) }) { return 3 }
    return 1
  }

  private enum Element {
    case fire, earth, air, water

    var label: String {
      switch self {
      case .fire: return "火"
      case .earth: return "土"
      case .air: return "风"
      case .water: return "水"
      }
    }
  }

  private static func element(of sign: Constellation) -> Element {
    switch sign {
    case .baiyang, .shizi, .sheshou: return .fire
    case .jinniu, .chunv, .mojie: return .earth
    case .shuangzi, .tiancheng, .shuiping: return .air
    case .juxie, .tianxie, .shuangyu: return .water
    }
  }

  private static func baseScore(
    elementA: Element, elementB: Element,
    signA: Constellation, signB: Constellation
  ) -> Int {
    if signA == signB { return 78 }
    switch (elementA, elementB) {
    case (.fire, .air), (.air, .fire): return 80
    case (.earth, .water), (.water, .earth): return 79
    case (.fire, .earth), (.earth, .fire): return 62
    case (.air, .water), (.water, .air): return 64
    case (.fire, .water), (.water, .fire): return 58
    case (.air, .earth), (.earth, .air): return 60
    default: return 70
    }
  }

  private static func mbtiAffinity(_ a: String?, _ b: String?) -> Int {
    guard let a, let b, a.count == 4, b.count == 4 else { return 0 }
    var bonus = 0
    if a.prefix(2) == b.prefix(2) { bonus += 4 }
    if a.suffix(2) == b.suffix(2) { bonus += 3 }
    if a.first == b.last || a.last == b.first { bonus += 2 }
    return bonus
  }

  private static func advice(for tier: RelationTier, mbtiBonus: Int, dimensions: [String] = []) -> String {
    var text: String
    switch tier {
    case .harmony:
      text = "保持独立空间，避免过度同质化；定期一起尝试新事物。"
    case .balance:
      text = "尊重差异即尊重互补：一方表达需求时，另一方先倾听再回应。"
    case .tension:
      text = "冲突往往是成长信号；约定「冷静 20 分钟再谈」的规则。"
    case .mystery:
      text = "神秘感是吸引力来源，也需要主动分享日常以建立信任。"
    }
    if mbtiBonus >= 6 {
      text += " MBTI 维度显示你们在认知与决策风格上有天然默契。"
    }
    if !dimensions.isEmpty {
      text += " 本次参考了\(dimensions.joined(separator: "、"))等已填写信息；未填项未纳入评分。"
    }
    return text
  }
}
