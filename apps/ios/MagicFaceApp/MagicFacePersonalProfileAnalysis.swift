import Foundation

/// 个人档案分析 — 星座、属相、MBTI、生辰八字解读。
public struct MagicFacePersonalProfileSnapshot: Codable {
  public var constellationName: String
  public var constellationSummary: String
  public var zodiacAnimal: String
  public var zodiacSummary: String
  public var mbti: String?
  public var mbtiSummary: String?
  public var bazi: MagicFaceAPIClient.BaziResponse?
}

public enum MagicFacePersonalProfileAnalysis {

  private static let zhiToAnimal: [String: String] = [
    "子": "鼠", "丑": "牛", "寅": "虎", "卯": "兔",
    "辰": "龙", "巳": "蛇", "午": "马", "未": "羊",
    "申": "猴", "酉": "鸡", "戌": "狗", "亥": "猪",
  ]

  private static let zodiacAnimalOrder = ["鼠", "牛", "虎", "兔", "龙", "蛇", "马", "羊", "猴", "鸡", "狗", "猪"]

  public static func zodiacAnimal(from bazi: MagicFaceAPIClient.BaziResponse?) -> String? {
    guard let zhi = bazi?.pillars["year"]?.zhi else { return nil }
    return zhiToAnimal[zhi]
  }

  /// 按公历年份推算的民俗生肖（以元旦为界，不含春节修正）。
  public static func gregorianZodiacAnimal(for birthDate: Date, calendar: Calendar = .current) -> String {
    let year = calendar.component(.year, from: birthDate)
    let index = ((year - 4) % 12 + 12) % 12
    return zodiacAnimalOrder[index]
  }

  /// 当公历年份生肖与八字年柱生肖不一致时，说明农历春节边界原因。
  public static func zodiacCalendarNote(
    birthDate: Date,
    bazi: MagicFaceAPIClient.BaziResponse?
  ) -> String? {
    guard let bazi, let lunarAnimal = zodiacAnimal(from: bazi) else { return nil }
    let gregorianAnimal = gregorianZodiacAnimal(for: birthDate)
    guard gregorianAnimal != lunarAnimal else { return nil }
    let year = Calendar.current.component(.year, from: birthDate)
    let yearPillar = bazi.pillars["year"]?.ganZhi ?? ""
    return "生肖以八字农历年柱为准，不是按公历 \(year) 年计算。你出生于公历 \(year) 年，但当日农历为「\(bazi.lunarDate)」，年柱 \(yearPillar) 仍属\(lunarAnimal)年（通常春节后才换至\(gregorianAnimal)年）。"
  }

  public static func zodiacHeadline(
    birthDate: Date,
    bazi: MagicFaceAPIClient.BaziResponse?
  ) -> String {
    guard let animal = zodiacAnimal(from: bazi) else { return "生肖待排盘" }
    let yearPillar = bazi?.pillars["year"]?.ganZhi ?? ""
    if yearPillar.isEmpty { return "属\(animal)" }
    return "属\(animal) · \(yearPillar)年"
  }

  public static let chineseZodiacAnimals = ["鼠", "牛", "虎", "兔", "龙", "蛇", "马", "羊", "猴", "鸡", "狗", "猪"]

  /// 命理档案输入 — 支持部分填写、手动指定生肖/星座、生日未知。
  public struct AstroProfileInput: Equatable {
    public var birthDate: Date?
    public var birthTimeKnown: Bool
    public var birthTime: Date
    public var zodiacAnimal: String?
    public var constellation: MagicFaceAstroEngine.Constellation?
    public var bloodType: MagicFaceBloodType?
    public var mbti: String?

    public static var empty: AstroProfileInput {
      AstroProfileInput(
        birthDate: nil,
        birthTimeKnown: false,
        birthTime: MagicFaceUserProfile.defaultBirthTime,
        zodiacAnimal: nil,
        constellation: nil,
        bloodType: nil,
        mbti: nil
      )
    }

    public static func from(profile: MagicFaceUserProfile) -> AstroProfileInput {
      AstroProfileInput(
        birthDate: profile.birthDate,
        birthTimeKnown: profile.birthTimeKnown,
        birthTime: profile.birthTime,
        zodiacAnimal: nil,
        constellation: nil,
        bloodType: profile.bloodType,
        mbti: profile.mbti
      )
    }

    public var hasAnyField: Bool {
      birthDate != nil
        || zodiacAnimal != nil
        || constellation != nil
        || bloodType != nil
        || !(mbti?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
    }

    public func effectiveZodiac(bazi: MagicFaceAPIClient.BaziResponse?) -> String? {
      if let zodiacAnimal { return zodiacAnimal }
      if let fromBazi = MagicFacePersonalProfileAnalysis.zodiacAnimal(from: bazi) { return fromBazi }
      if let birthDate { return MagicFacePersonalProfileAnalysis.gregorianZodiacAnimal(for: birthDate) }
      return nil
    }

    public func effectiveConstellation(bazi: MagicFaceAPIClient.BaziResponse?) -> MagicFaceAstroEngine.Constellation? {
      if let constellation { return constellation }
      if let birthDate { return MagicFaceAstroEngine.constellation(for: birthDate) }
      return nil
    }

    public var hasValidMBTI: Bool {
      let trimmed = mbti?.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
      return trimmed?.count == 4
    }

    public func showsZodiacSection(bazi: MagicFaceAPIClient.BaziResponse?) -> Bool {
      zodiacAnimal != nil || effectiveZodiac(bazi: bazi) != nil
    }

    public func showsConstellationSection(bazi: MagicFaceAPIClient.BaziResponse?) -> Bool {
      effectiveConstellation(bazi: bazi) != nil
    }

    public func showsMBTISection() -> Bool { hasValidMBTI }

    public func showsBloodSection() -> Bool { bloodType != nil }

    public func showsBaziSection(bazi: MagicFaceAPIClient.BaziResponse?, baziLoading: Bool, baziError: String?) -> Bool {
      guard birthDate != nil else { return false }
      return bazi != nil || baziLoading || baziError != nil
    }

    public func showsWuxingSection(bazi: MagicFaceAPIClient.BaziResponse?, baziLoading: Bool) -> Bool {
      guard birthDate != nil else { return false }
      if baziLoading { return true }
      return bazi?.wuxingAnalysis != nil
    }

    public func showsAISummarySection(bazi: MagicFaceAPIClient.BaziResponse?, baziLoading: Bool) -> Bool {
      showsZodiacSection(bazi: bazi)
        || showsConstellationSection(bazi: bazi)
        || showsMBTISection()
        || showsBloodSection()
        || showsBaziSection(bazi: bazi, baziLoading: baziLoading, baziError: nil)
    }

    public func asUserProfile() -> MagicFaceUserProfile {
      var p = MagicFaceUserProfile(
        birthDate: birthDate ?? MagicFaceUserProfile.defaultBirthDate,
        birthTime: birthTime,
        birthTimeKnown: birthTimeKnown
      )
      p.bloodType = bloodType
      p.mbti = mbti
      return p
    }

    public func baziBirthTimeString() -> String {
      guard birthDate != nil else { return MagicFaceUserProfile.baziDefaultBirthTime }
      guard birthTimeKnown else { return MagicFaceUserProfile.baziDefaultBirthTime }
      let calendar = Calendar.current
      let hour = calendar.component(.hour, from: birthTime)
      let minute = calendar.component(.minute, from: birthTime)
      return String(format: "%02d:%02d", hour, minute)
    }
  }

  /// 四柱天干地支五行计数（娱乐参考）。
  public static func wuxingScores(from bazi: MagicFaceAPIClient.BaziResponse) -> [String: Int] {
    var scores = ["木": 0, "火": 0, "土": 0, "金": 0, "水": 0]
    for key in ["year", "month", "day", "hour"] {
      guard let pillar = bazi.pillars[key] else { continue }
      if let gan = pillar.ganWuxing, !gan.isEmpty { scores[gan, default: 0] += 1 }
      if let zhi = pillar.zhiWuxing, !zhi.isEmpty { scores[zhi, default: 0] += 1 }
    }
    return scores
  }

  public static func wuxingDistributionText(from bazi: MagicFaceAPIClient.BaziResponse) -> String {
    let scores = wuxingScores(from: bazi)
    return ["木", "火", "土", "金", "水"]
      .map { "\($0)\(scores[$0] ?? 0)" }
      .joined(separator: " · ")
  }

  public static func wuxingSummary(from bazi: MagicFaceAPIClient.BaziResponse) -> String {
    "日主\(bazi.dayMaster)\(bazi.dayMasterWuxing) · \(wuxingDistributionText(from: bazi))"
  }

  public static func wuxingShortLabel(from bazi: MagicFaceAPIClient.BaziResponse) -> String {
    bazi.dayMasterWuxing + "命"
  }

  public static func constellationSummary(for sign: MagicFaceAstroEngine.Constellation) -> String {
    switch sign {
    case .baiyang:
      return "火象星座，行动力强、直率热情。你习惯先行动再思考，适合开拓型角色；需注意冲动与耐心之间的平衡。"
    case .jinniu:
      return "土象星座，务实稳重、感官敏锐。你重视安全感与品质，做事有耐力；偶尔需避免过于固执或慢热。"
    case .shuangzi:
      return "风象星座，思维敏捷、善于沟通。你好奇心强、适应力佳；需留意注意力分散与深度专注。"
    case .juxie:
      return "水象星座，情感细腻、重归属感。你直觉强、护短顾家；情绪起伏时需给自己独处空间。"
    case .shizi:
      return "火象星座，自信外放、领导气质。你慷慨有舞台感，适合被看见；也要学会倾听与示弱。"
    case .chunv:
      return "土象星座，细致严谨、追求完美。你分析力强、可靠；避免过度挑剔自己与他人。"
    case .tiancheng:
      return "风象星座，追求和谐、审美出众。你擅长协调关系与权衡；决策时别因犹豫而错失时机。"
    case .tianxie:
      return "水象星座，意志坚定、洞察力强。你情感浓烈、有神秘吸引力；信任建立后关系极深。"
    case .sheshou:
      return "火象星座，自由乐观、视野开阔。你热爱探索与真理；需兼顾理想与现实的落地。"
    case .mojie:
      return "土象星座，目标导向、责任感强。你自律能扛事，适合长期规划；记得留出放松与玩乐。"
    case .shuiping:
      return "风象星座，独立理性、人道关怀。你重视理念与独特性；亲密关系中需要精神共鸣。"
    case .shuangyu:
      return "水象星座，浪漫敏感、共情力强。你想象力丰富、艺术气质；需建立边界以免能量耗散。"
    }
  }

  public static func zodiacSummary(for animal: String) -> String {
    switch animal {
    case "鼠": return "机智灵活、善于积累资源，社交中观察力突出，宜把握细节与时机。"
    case "牛": return "勤恳踏实、耐力强，重承诺与稳定，是团队里可靠的基石。"
    case "虎": return "勇敢果断、有领袖气场，敢闯敢拼，需学会策略与倾听。"
    case "兔": return "温和细腻、人缘佳，审美与 diplomacy 出色，宜保持内心边界。"
    case "龙": return "志向远大、魅力强，创造力与自信并存，适合引领与开创。"
    case "蛇": return "智慧深沉、直觉敏锐，善于谋略与洞察，表达时可更直接。"
    case "马": return "热情自由、行动快，热爱挑战与新鲜，需留意节奏与持久力。"
    case "羊": return "温柔善良、重情重义，艺术感与包容力强，宜增强决断力。"
    case "猴": return "聪明机敏、适应力强，点子多、学习快，专注一事时更易出成绩。"
    case "鸡": return "认真细致、讲原则，效率与审美兼备，偶尔需放松完美主义。"
    case "狗": return "忠诚正直、责任感强，重情义与公平，是值得信赖的伙伴。"
    case "猪": return "厚道慷慨、享受生活，乐观包容，宜在享乐与目标间取得平衡。"
    default: return "传统生肖文化中的性格参考，可与面相、八字综合理解。"
    }
  }

  public static func mbtiSummary(for type: String) -> String? {
    let summaries: [String: String] = [
      "INTJ": "战略家型 — 独立理性、长远规划，擅长系统思考；宜表达情感以增进亲密。",
      "INTP": "逻辑学家型 — 好奇求真、概念能力强，喜欢探索原理；需将想法落地执行。",
      "ENTJ": "指挥官型 — 果断高效、组织力强，目标导向；注意倾听与团队感受。",
      "ENTP": "辩论家型 — 思维跳跃、创新挑战现状，点子多；专注完成比发散更重要。",
      "INFJ": "提倡者型 — 理想主义、洞察人心，重意义与深度；需保护自身能量边界。",
      "INFP": "调停者型 — 价值观驱动、共情力强，创意与真诚并存；宜增强现实规划。",
      "ENFJ": "主人公型 — 鼓舞他人、善于协调，重关系与成长；别忽视自己的需求。",
      "ENFP": "竞选者型 — 热情开放、可能性思维，感染力强；需培养持续与条理。",
      "ISTJ": "物流师型 — 可靠严谨、重规则与责任，执行力强；可适度灵活变通。",
      "ISFJ": "守卫者型 — 体贴尽责、守护身边人，细节与记忆力强；学会说「不」。",
      "ESTJ": "总经理型 — 务实组织、效率优先，标准清晰；兼顾人情与流程。",
      "ESFJ": "执政官型 — 热心合群、重和谐与传统，服务他人；保留独立思考空间。",
      "ISTP": "鉴赏家型 — 冷静动手、问题解决者，适应现场变化；长期目标需书面化。",
      "ISFP": "探险家型 — 温和审美、活在当下，感受力丰富；重大决定可多收集信息。",
      "ESTP": "企业家型 — 行动派、善读局势，享受挑战与即时反馈；考虑长远后果。",
      "ESFP": "表演者型 — 活力社交、体验导向，带给人快乐；理财与规划同样重要。",
    ]
    let key = type.uppercased()
    guard key.count == 4 else { return nil }
    return summaries[key]
  }

  // MARK: - 分析维度综合解读

  public struct AstroDimensionInsight: Sendable {
    public var headline: String
    public var summary: String
    public var blendNote: String
  }

  public static func zodiacInsight(
    input: AstroProfileInput,
    bazi: MagicFaceAPIClient.BaziResponse?
  ) -> AstroDimensionInsight {
    let sign = input.effectiveConstellation(bazi: bazi)
    guard let animal = input.effectiveZodiac(bazi: bazi) else {
      return AstroDimensionInsight(
        headline: "无",
        summary: "未填写生肖。可填写出生日期自动推算，或直接选择生肖。",
        blendNote: "生肖可与星座、MBTI、血型、八字五行交叉理解。"
      )
    }
    let headline: String = {
      if input.zodiacAnimal != nil { return "属\(animal)" }
      if let birth = input.birthDate {
        return zodiacHeadline(birthDate: birth, bazi: bazi)
      }
      return "属\(animal)"
    }()
    var summary = zodiacSummary(for: animal)
    if let birth = input.birthDate, let calendarNote = zodiacCalendarNote(birthDate: birth, bazi: bazi) {
      summary = "\(calendarNote) \(summary)"
    }
    let signName = sign?.displayName ?? "星座"
    let mbtiHint = input.mbti.flatMap { mbtiSummary(for: $0) }.map { "；\(signName)的外显节奏与 \($0.prefix(20))…" } ?? ""
    let bloodHint = input.bloodType.map { "，\($0.displayName)血型在处事风格上\($0.traits.prefix(2).joined(separator: "、"))特质与生肖底色相互映衬" } ?? ""
    let baziHint: String = {
      guard let bazi else { return "" }
      return "。八字日主\(bazi.dayMaster)\(bazi.dayMasterWuxing)与「\(animal)」年支形成\(bazi.dayMasterWuxing)命格局，生肖本能与命局五行共同塑造行动偏好"
    }()
    return AstroDimensionInsight(
      headline: headline,
      summary: summary,
      blendNote: "生肖侧重农历年支本能\(mbtiHint)\(bloodHint)\(baziHint)。"
    )
  }

  public static func zodiacInsight(
    profile: MagicFaceUserProfile,
    bazi: MagicFaceAPIClient.BaziResponse?
  ) -> AstroDimensionInsight {
    zodiacInsight(input: .from(profile: profile), bazi: bazi)
  }

  public static func constellationInsight(
    input: AstroProfileInput,
    bazi: MagicFaceAPIClient.BaziResponse?
  ) -> AstroDimensionInsight {
    guard let sign = input.effectiveConstellation(bazi: bazi) else {
      return AstroDimensionInsight(
        headline: "无",
        summary: "未填写星座。可填写出生日期自动推算，或直接选择星座。",
        blendNote: "星座可与生肖、MBTI、血型、八字五行交叉理解。"
      )
    }
    let summary = constellationSummary(for: sign)
    let animal = input.effectiveZodiac(bazi: bazi)
    let animalHint = animal.map { "农历「\($0)」的内敛本能与\(sign.displayName)的外显气质形成表里互补" } ?? "可与农历生肖对照表里能量"
    let mbtiHint = input.mbti.map { "，MBTI \($0) 在认知决策层为星座特质提供具体表达路径" } ?? ""
    let wuxingHint: String = {
      guard let bazi else { return "" }
      return "；八字\(bazi.dayMasterWuxing)日主为星座元素增添东方五行语境"
    }()
    return AstroDimensionInsight(
      headline: sign.displayName,
      summary: summary,
      blendNote: "\(animalHint)\(mbtiHint)\(wuxingHint)。"
    )
  }

  public static func constellationInsight(
    profile: MagicFaceUserProfile,
    bazi: MagicFaceAPIClient.BaziResponse?
  ) -> AstroDimensionInsight {
    constellationInsight(input: .from(profile: profile), bazi: bazi)
  }

  public static func mbtiInsight(
    input: AstroProfileInput,
    bazi: MagicFaceAPIClient.BaziResponse?
  ) -> AstroDimensionInsight {
    let mbti = input.mbti?.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    guard let mbti, mbti.count == 4, let summary = mbtiSummary(for: mbti) else {
      return AstroDimensionInsight(
        headline: "无",
        summary: "未填写 MBTI。可选择人格类型以获得与星座、生肖、八字交叉的解读。",
        blendNote: "MBTI 描述认知与决策偏好，可与星座外显气质、八字五行格局对照理解。"
      )
    }
    let signName = input.effectiveConstellation(bazi: bazi)?.displayName ?? "星座"
    let bloodHint = input.bloodType.map { "；\($0.displayName)血型在情绪表达方式上为 \(mbti) 增添\($0.title)色彩" } ?? ""
    let baziHint: String = {
      guard let bazi else { return "" }
      return "；日主\(bazi.dayMaster)\(bazi.dayMasterWuxing)提示你在压力下的能量消耗与恢复节奏"
    }()
    return AstroDimensionInsight(
      headline: mbti,
      summary: summary,
      blendNote: "\(signName)的社交面具与 \(mbti) 的内在决策逻辑常呈现「外热内冷」或「外柔内刚」的层次\(bloodHint)\(baziHint)。"
    )
  }

  public static func mbtiInsight(
    profile: MagicFaceUserProfile,
    bazi: MagicFaceAPIClient.BaziResponse?
  ) -> AstroDimensionInsight {
    mbtiInsight(input: .from(profile: profile), bazi: bazi)
  }

  public static func bloodTypeInsight(
    input: AstroProfileInput,
    bazi: MagicFaceAPIClient.BaziResponse?
  ) -> AstroDimensionInsight {
    guard let blood = input.bloodType else {
      return AstroDimensionInsight(
        headline: "无",
        summary: "未填写血型。可选择血型以获得娱乐向的性格参考与跨维度综合解读。",
        blendNote: "血型解读侧重日常处事与情绪节奏，可与 MBTI、星座形成三角印证。"
      )
    }
    let report = MagicFaceBloodType.personalityReport(for: blood)
    let signName = input.effectiveConstellation(bazi: bazi)?.displayName ?? "星座"
    let mbtiHint = input.mbti.map { "；与 MBTI \($0) 对照，可分辨「本能反应」与「理性决策」的差异" } ?? ""
    let wuxingHint: String = {
      guard let bazi else { return "" }
      return "；八字喜\(bazi.xiYongShen?.favorable.joined(separator: "、") ?? bazi.dayMasterWuxing)能量时，\(blood.displayName)型的\(blood.traits.first ?? "特质")更易顺畅发挥"
    }()
    return AstroDimensionInsight(
      headline: blood.displayName,
      summary: "\(report.title)：\(report.summary)",
      blendNote: "\(signName)的表达方式与\(blood.displayName)型\(report.traits.prefix(2).joined(separator: "、"))特质相互强化\(mbtiHint)\(wuxingHint)。"
    )
  }

  public static func bloodTypeInsight(
    profile: MagicFaceUserProfile,
    bazi: MagicFaceAPIClient.BaziResponse?
  ) -> AstroDimensionInsight {
    bloodTypeInsight(input: .from(profile: profile), bazi: bazi)
  }

  public static func baziInsight(
    input: AstroProfileInput,
    bazi: MagicFaceAPIClient.BaziResponse?
  ) -> AstroDimensionInsight {
    guard input.birthDate != nil else {
      return AstroDimensionInsight(
        headline: "无",
        summary: "未提供出生日期，无法排八字。填写生日后可自动排盘（时间未知则按 12:00）。",
        blendNote: "八字以年月日时四柱呈现命局骨架，可与生肖年支、五行喜忌及星座气质综合阅读。"
      )
    }
    guard let bazi else {
      return AstroDimensionInsight(
        headline: "排盘中",
        summary: "正在根据出生日期与时间排列四柱八字，请稍候。",
        blendNote: "八字以年月日时四柱呈现命局骨架，可与生肖年支、五行喜忌及星座气质综合阅读。"
      )
    }
    let animal = input.effectiveZodiac(bazi: bazi).map { "属\($0)" } ?? ""
    let signName = input.effectiveConstellation(bazi: bazi)?.displayName ?? "星座"
    return AstroDimensionInsight(
      headline: bazi.display,
      summary: bazi.summary,
      blendNote: "\(animal)年支与\(signName)公历气质并存；\(bazi.deepSummary ?? "命局深浅需结合大运流年观察。") MBTI 与血型则描述现代心理学视角下的行为偏好。"
    )
  }

  public static func baziInsight(
    profile: MagicFaceUserProfile,
    bazi: MagicFaceAPIClient.BaziResponse?
  ) -> AstroDimensionInsight {
    baziInsight(input: .from(profile: profile), bazi: bazi)
  }

  public static func wuxingInsight(
    input: AstroProfileInput,
    bazi: MagicFaceAPIClient.BaziResponse?
  ) -> AstroDimensionInsight {
    guard input.birthDate != nil else {
      return AstroDimensionInsight(
        headline: "无",
        summary: "未提供出生日期，无法分析五行。填写生日并排盘后，将展示木火土金水的分布与平衡建议。",
        blendNote: "五行是八字命理的核心语言，与星座四元素、生肖年支可形成东西方能量对照。"
      )
    }
    guard let bazi else {
      return AstroDimensionInsight(
        headline: "待排盘",
        summary: "五行分析依赖八字四柱，排盘完成后将展示木火土金水的分布与平衡建议。",
        blendNote: "五行是八字命理的核心语言，与星座四元素、生肖年支可形成东西方能量对照。"
      )
    }
    let dist = wuxingDistributionText(from: bazi)
    let wxSummary = bazi.wuxingAnalysis?.summary ?? wuxingSummary(from: bazi)
    let sign = input.effectiveConstellation(bazi: bazi)
    let elementMap: [MagicFaceAstroEngine.Constellation: String] = [
      .baiyang: "火", .shizi: "火", .sheshou: "火",
      .jinniu: "土", .chunv: "土", .mojie: "土",
      .shuangzi: "风", .tiancheng: "风", .shuiping: "风",
      .juxie: "水", .tianxie: "水", .shuangyu: "水",
    ]
    let signElement = sign.map { elementMap[$0] ?? "多元" } ?? "多元"
    let signName = sign?.displayName ?? "星座"
    let xyNote: String = {
      guard let xy = bazi.xiYongShen else { return "" }
      return "喜\(xy.favorable.joined(separator: "、"))、忌\(xy.unfavorable.isEmpty ? "无" : xy.unfavorable.joined(separator: "、"))，"
    }()
    return AstroDimensionInsight(
      headline: "\(bazi.dayMasterWuxing)命 · \(dist)",
      summary: wxSummary,
      blendNote: "\(xyNote)\(signName)属\(signElement)象元素，与日主\(bazi.dayMasterWuxing)形成\(bazi.wuxingAnalysis?.balanceLevel ?? "中和")格局；血型与 MBTI 描述日常能量分配方式，五行则指向命局层面的补泻方向。"
    )
  }

  public static func wuxingInsight(
    profile: MagicFaceUserProfile,
    bazi: MagicFaceAPIClient.BaziResponse?
  ) -> AstroDimensionInsight {
    wuxingInsight(input: .from(profile: profile), bazi: bazi)
  }

  public struct HolisticAISummarySection: Identifiable, Sendable {
    public var id: String { title }
    public var title: String
    public var body: String
  }

  public static func holisticAISummarySections(
    input: AstroProfileInput,
    bazi: MagicFaceAPIClient.BaziResponse?
  ) -> [HolisticAISummarySection] {
    let mbti = input.mbti?.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    let ctx = holisticContext(
      sign: input.effectiveConstellation(bazi: bazi),
      animal: input.effectiveZodiac(bazi: bazi),
      mbti: (mbti?.count == 4) ? mbti : nil,
      blood: input.bloodType,
      bazi: bazi
    )

    return [
      HolisticAISummarySection(title: "个人", body: holisticPersonalityParagraph(ctx: ctx)),
      HolisticAISummarySection(title: "运势", body: holisticFortuneParagraph(ctx: ctx)),
      HolisticAISummarySection(title: "事业", body: holisticCareerParagraph(ctx: ctx)),
      HolisticAISummarySection(title: "婚姻", body: holisticMarriageParagraph(ctx: ctx)),
      HolisticAISummarySection(title: "家庭", body: holisticFamilyParagraph(ctx: ctx)),
    ]
  }

  public static func holisticAISummarySections(
    profile: MagicFaceUserProfile,
    bazi: MagicFaceAPIClient.BaziResponse?
  ) -> [HolisticAISummarySection] {
    holisticAISummarySections(input: .from(profile: profile), bazi: bazi)
  }

  public static func holisticAISummaryDisclaimer() -> String {
    "以上内容融合生肖、星座、MBTI、血型、八字与五行等多维信息，仅供娱乐与自我觉察参考，不构成医学或命运论断。"
  }

  private struct HolisticContext {
    var sign: MagicFaceAstroEngine.Constellation?
    var animal: String?
    var mbti: String?
    var blood: MagicFaceBloodType?
    var bazi: MagicFaceAPIClient.BaziResponse?
    var dayWuxing: String?
    var favorable: [String]
    var unfavorable: [String]
    var wuxingBalance: String?
  }

  private static func holisticContext(
    sign: MagicFaceAstroEngine.Constellation?,
    animal: String?,
    mbti: String?,
    blood: MagicFaceBloodType?,
    bazi: MagicFaceAPIClient.BaziResponse?
  ) -> HolisticContext {
    HolisticContext(
      sign: sign,
      animal: animal,
      mbti: (mbti?.count == 4) ? mbti : nil,
      blood: blood,
      bazi: bazi,
      dayWuxing: bazi?.dayMasterWuxing,
      favorable: bazi?.xiYongShen?.favorable ?? [],
      unfavorable: bazi?.xiYongShen?.unfavorable ?? [],
      wuxingBalance: bazi?.wuxingAnalysis?.balanceLevel
    )
  }

  private static func holisticIdentityPhrase(ctx: HolisticContext) -> String {
    var traits: [String] = []
    if let animal = ctx.animal { traits.append("属\(animal)的\(zodiacTraitKeyword(animal))") }
    if let sign = ctx.sign { traits.append("\(sign.displayName)的\(constellationTraitKeyword(sign))") }
    if let mbti = ctx.mbti { traits.append("\(mbti) 型人的\(mbtiTraitKeyword(mbti))") }
    if let blood = ctx.blood { traits.append("\(blood.displayName)血型的\(bloodTraitKeyword(blood))") }
    if let wx = ctx.dayWuxing { traits.append("八字\(wx)日主的\(wuxingTraitKeyword(wx))") }
    guard !traits.isEmpty else { return "你" }
    if traits.count == 1 { return "作为\(traits[0])的你" }
    let head = traits.dropLast().joined(separator: "、")
    return "作为\(head)与\(traits.last!)交织的你"
  }

  private static func holisticPersonalityParagraph(ctx: HolisticContext) -> String {
    let identity = holisticIdentityPhrase(ctx: ctx)
    let inner = holisticInnerDrive(ctx: ctx)
    let outer = holisticOuterStyle(ctx: ctx)
    let tension = holisticPersonalityTension(ctx: ctx)
    return "\(identity)，内在驱动力来自\(inner)，外在呈现则带有\(outer)的色彩。\(tension) "
  }

  private static func holisticFortuneParagraph(ctx: HolisticContext) -> String {
    var parts: [String] = []
    if let bazi = ctx.bazi, let ln = bazi.currentLiuNian {
      parts.append("\(ln.year) 流年【\(ln.ganZhi)】为你带来\(liuNianFortuneKeyword(ln.ganZhi))的能量基调")
    }
    if let wx = ctx.bazi?.wuxingAnalysis {
      parts.append("命局五行\(wx.balanceLevel)，\(wx.summary)")
    } else if let wx = ctx.dayWuxing {
      parts.append("日主\(wx)主导当下气场，宜顺势而为、避免硬碰硬")
    }
    if !ctx.favorable.isEmpty {
      let favor = ctx.favorable.joined(separator: "、")
      let avoid = ctx.unfavorable.isEmpty ? "过偏五行" : ctx.unfavorable.joined(separator: "、")
      parts.append("喜\(favor)、忌\(avoid)，多亲近喜用能量有助于运势回升")
    }
    if let sign = ctx.sign {
      parts.append("\(sign.displayName)赋予你\(constellationFortuneKeyword(sign))的年度节奏，\(ctx.animal.map { "生肖\($0)年支" } ?? "本命")与流年互动时，保持耐心比急于求成更重要")
    } else {
      parts.append("结合已填写的命理信息，保持耐心比急于求成更有利于运势稳定")
    }
    return parts.joined(separator: "。") + "。"
  }

  private static func holisticCareerParagraph(ctx: HolisticContext) -> String {
    let core = holisticCareerAdvice(ctx: ctx)
    let wxTip: String = {
      guard let wx = ctx.dayWuxing else { return "" }
      return "结合\(wx)日主特质，\(wuxingCareerKeyword(wx))，并留意与同事、上级之间的节奏磨合。"
    }()
    return wxTip.isEmpty ? "\(core)。" : "\(core)。\(wxTip)"
  }

  private static func holisticMarriageParagraph(ctx: HolisticContext) -> String {
    let core = holisticLoveAdvice(ctx: ctx)
    let mbtiTip = ctx.mbti.map { "作为 \($0)，你在亲密关系中\(mbtiLoveKeyword($0))，宜主动表达而非等待对方猜测" } ?? "补充 MBTI 后可获得更精准的感情模式参考"
    return "\(core)。\(mbtiTip)。"
  }

  private static func holisticFamilyParagraph(ctx: HolisticContext) -> String {
    let core = holisticFamilyAdvice(ctx: ctx)
    let wuxingTip = holisticWuxingLifeTip(ctx: ctx)
    return "\(core)。\(wuxingTip)"
  }

  private static func holisticInnerDrive(ctx: HolisticContext) -> String {
    var parts: [String] = []
    if let animal = ctx.animal { parts.append(zodiacInnerKeyword(animal)) }
    if let sign = ctx.sign { parts.append(constellationInnerKeyword(sign)) }
    if let mbti = ctx.mbti { parts.append(mbtiInnerKeyword(mbti)) }
    if let wx = ctx.dayWuxing { parts.append(wuxingInnerKeyword(wx)) }
    let picked = Array(parts.prefix(3))
    return picked.isEmpty ? "自我成长与当下阶段目标" : picked.joined(separator: "与")
  }

  private static func holisticOuterStyle(ctx: HolisticContext) -> String {
    var parts: [String] = []
    if let sign = ctx.sign { parts.append(constellationOuterKeyword(sign)) }
    if let blood = ctx.blood { parts.append(bloodOuterKeyword(blood)) }
    if let mbti = ctx.mbti { parts.append(mbtiOuterKeyword(mbti)) }
    if let animal = ctx.animal { parts.append(zodiacOuterKeyword(animal)) }
    let picked = Array(parts.prefix(3))
    return picked.isEmpty ? "平和务实" : picked.joined(separator: "、")
  }

  private static func holisticPersonalityTension(ctx: HolisticContext) -> String {
    if let mbti = ctx.mbti, let blood = ctx.blood {
      return "有时你会在「\(bloodTraitKeyword(blood))」的日常节奏与「\(mbtiDecisionKeyword(mbti))」的决策方式之间寻找平衡，这恰恰构成你独特的性格层次。"
    }
    if let wx = ctx.dayWuxing, ctx.wuxingBalance == "偏旺" || ctx.wuxingBalance == "偏弱" {
      return "五行\(ctx.wuxingBalance ?? "起伏")时，情绪与行动力容易随环境波动，学会觉察自己的能量节律会让性格优势更稳定地发挥。"
    }
    return "当直觉、理性与情感同频时，你的亲和力与执行力会同步放大，周围人也更容易感受到你的可靠与温度。"
  }

  private static func holisticLoveAdvice(ctx: HolisticContext) -> String {
    let signLove = ctx.sign.map { constellationLoveKeyword($0) } ?? "重视真诚与情感交流"
    let animalLove = ctx.animal.map { zodiacLoveKeyword($0) } ?? "重视真诚与陪伴"
    let mbtiLove = ctx.mbti.map { mbtiLoveKeyword($0) } ?? "表达爱意时宜更直接"
    let bloodLove = ctx.blood.map { bloodLoveKeyword($0) } ?? "需要稳定的情绪回应"
    return "你\(animalLove)，\(signLove)，\(mbtiLove)，同时\(bloodLove)，适合寻找能读懂你外冷内热、也愿意与你共同成长的伴侣"
  }

  private static func holisticCareerAdvice(ctx: HolisticContext) -> String {
    let signCareer = ctx.sign.map { constellationCareerKeyword($0) } ?? "多元领域"
    let animalCareer = ctx.animal.map { zodiacCareerKeyword($0) } ?? "适合发挥人际敏感度"
    let mbtiCareer = ctx.mbti.map { mbtiCareerKeyword($0) } ?? "宜选择能发挥判断力的岗位"
    let wxCareer = ctx.dayWuxing.map { wuxingCareerKeyword($0) } ?? "长期积累比短期冲刺更重要"
    return "适合在\(signCareer)领域深耕，\(animalCareer)，\(mbtiCareer)，而\(wxCareer)是你职业进阶的关键支点"
  }

  private static func holisticFamilyAdvice(ctx: HolisticContext) -> String {
    let signFamily = ctx.sign.map { constellationFamilyKeyword($0) } ?? "重视家人之间的理解与支持"
    let animalFamily = ctx.animal.map { zodiacFamilyKeyword($0) } ?? "你是家人情感上的粘合剂"
    let bloodFamily = ctx.blood.map { bloodFamilyKeyword($0) } ?? "用行动表达关心"
    return "你\(animalFamily)，\(signFamily)，\(bloodFamily)，宜在承担与倾诉之间留出沟通空间，让家人既感受到你的付出，也看见你的需要"
  }

  private static func holisticWuxingLifeTip(ctx: HolisticContext) -> String {
    guard !ctx.favorable.isEmpty else {
      return "完善八字排盘后，五行喜忌将为你提供更具体的生活调适方向。"
    }
    let favor = ctx.favorable.joined(separator: "、")
    let avoid = ctx.unfavorable.isEmpty ? "过偏之五行" : ctx.unfavorable.joined(separator: "、")
    return "命局喜\(favor)、忌\(avoid)，日常可多亲近\(favor)属性的颜色、方位与作息节奏，在婚恋、事业与家庭重大抉择前给自己一段静心沉淀的时间，往往更易做出贴合本心的选择。"
  }

  // MARK: - 关键词库（娱乐向）

  private static func liuNianFortuneKeyword(_ ganZhi: String) -> String {
    let zhi = ganZhi.last.map(String.init) ?? ""
    switch zhi {
    case "子", "亥": return "流动与变化"
    case "寅", "卯": return "生长与开拓"
    case "巳", "午": return "活跃与表达"
    case "申", "酉": return "收敛与精进"
    case "辰", "戌", "丑", "未": return "沉淀与调整"
    default: return "平稳过渡"
    }
  }

  private static func constellationFortuneKeyword(_ sign: MagicFaceAstroEngine.Constellation) -> String {
    switch sign {
    case .baiyang, .shizi, .sheshou: return "进取突破"
    case .jinniu, .chunv, .mojie: return "稳扎稳打"
    case .shuangzi, .tiancheng, .shuiping: return "灵活变通"
    case .juxie, .tianxie, .shuangyu: return "内省蓄力"
    }
  }

  private static func zodiacTraitKeyword(_ animal: String) -> String {
    switch animal {
    case "鼠": return "机敏"
    case "牛": return "沉稳"
    case "虎": return "果敢"
    case "兔": return "温润"
    case "龙": return "气魄"
    case "蛇": return "深邃"
    case "马": return "热忱"
    case "羊": return "柔和"
    case "猴": return "灵动"
    case "鸡": return "精干"
    case "狗": return "赤诚"
    case "猪": return "宽厚"
    default: return "本色"
    }
  }

  private static func constellationTraitKeyword(_ sign: MagicFaceAstroEngine.Constellation) -> String {
    switch sign {
    case .baiyang, .shizi, .sheshou: return "热情"
    case .jinniu, .chunv, .mojie: return "务实"
    case .shuangzi, .tiancheng, .shuiping: return "通透"
    case .juxie, .tianxie, .shuangyu: return "深情"
    }
  }

  private static func mbtiTraitKeyword(_ mbti: String) -> String {
    if mbti.hasPrefix("E") { return "外放" }
    if mbti.hasPrefix("I") { return "内省" }
    return "独特"
  }

  private static func wuxingTraitKeyword(_ wx: String) -> String {
    switch wx {
    case "木": return "生发"
    case "火": return "明亮"
    case "土": return "承载"
    case "金": return "果决"
    case "水": return "流动"
    default: return "中和"
    }
  }

  private static func zodiacInnerKeyword(_ animal: String) -> String {
    switch animal {
    case "鼠": return "对信息与机会的敏锐捕捉"
    case "牛": return "对承诺与秩序的坚守"
    case "虎": return "对挑战与主导权的渴望"
    case "兔": return "对和谐与安全的珍视"
    case "龙": return "对成就与舞台的追求"
    case "蛇": return "对本质与策略的洞察"
    case "马": return "对自由与速度的热爱"
    case "羊": return "对美感与温情的向往"
    case "猴": return "对变化与智慧的兴奋"
    case "鸡": return "对标准与效率的坚持"
    case "狗": return "对道义与忠诚的守护"
    case "猪": return "对富足与善意的分享"
    default: return "对安稳的向往"
    }
  }

  private static func constellationInnerKeyword(_ sign: MagicFaceAstroEngine.Constellation) -> String {
    switch sign {
    case .baiyang: return "率先行动的勇气"
    case .jinniu: return "感官与物质世界的踏实感"
    case .shuangzi: return "对新知的持续好奇"
    case .juxie: return "对归属感与记忆的眷恋"
    case .shizi: return "被看见与被认可的渴望"
    case .chunv: return "对秩序与完善的追求"
    case .tiancheng: return "对公平与美的平衡感"
    case .tianxie: return "对深度连接的执念"
    case .sheshou: return "对远方与意义的探索"
    case .mojie: return "对目标与结构的掌控欲"
    case .shuiping: return "对理念与独立的坚持"
    case .shuangyu: return "对想象与共情的沉浸"
    }
  }

  private static func mbtiInnerKeyword(_ mbti: String) -> String {
    let t = mbti.uppercased()
    if t.contains("N") && t.contains("T") { return "抽象逻辑与系统思考" }
    if t.contains("N") && t.contains("F") { return "价值导向与意义感" }
    if t.contains("S") && t.contains("J") { return "经验积累与步骤执行" }
    if t.contains("S") && t.contains("P") { return "现场应变与即时体验" }
    return "自我觉察与成长意愿"
  }

  private static func wuxingInnerKeyword(_ wx: String) -> String {
    switch wx {
    case "木": return "向上生长与开拓的冲劲"
    case "火": return "表达与被点燃的热情"
    case "土": return "承载与守成的定力"
    case "金": return "裁断与精炼的清醒"
    case "水": return "迂回与包容的智慧"
    default: return "顺势而为的韧性"
    }
  }

  private static func constellationOuterKeyword(_ sign: MagicFaceAstroEngine.Constellation) -> String {
    switch sign {
    case .baiyang, .shizi, .sheshou: return "直率爽朗"
    case .jinniu, .chunv, .mojie: return "沉稳内敛"
    case .shuangzi, .tiancheng, .shuiping: return "轻快健谈"
    case .juxie, .tianxie, .shuangyu: return "温柔敏感"
    }
  }

  private static func mbtiOuterKeyword(_ mbti: String) -> String {
    mbti.first == "E" ? "主动社交" : "安静观察"
  }

  private static func zodiacOuterKeyword(_ animal: String) -> String {
    switch animal {
    case "虎", "龙", "马": return "有气场"
    case "兔", "羊", "猪": return "好相处"
    case "蛇", "鼠", "猴": return "反应快"
    default: return "让人安心"
    }
  }

  private static func mbtiDecisionKeyword(_ mbti: String) -> String {
    if mbti.contains("T") { return "理性裁断" }
    if mbti.contains("F") { return "情感共鸣" }
    return "直觉判断"
  }

  private static func constellationLoveKeyword(_ sign: MagicFaceAstroEngine.Constellation) -> String {
    switch sign {
    case .baiyang, .shizi, .sheshou: return "爱得热烈直接"
    case .jinniu, .chunv, .mojie: return "重视稳定与承诺"
    case .shuangzi, .tiancheng, .shuiping: return "需要精神交流与新鲜感"
    case .juxie, .tianxie, .shuangyu: return "渴望灵魂层面的深度绑定"
    }
  }

  private static func zodiacLoveKeyword(_ animal: String) -> String {
    switch animal {
    case "鼠", "猴": return "擅长营造轻松暧昧的氛围"
    case "牛", "狗": return "一旦认定便长久专一"
    case "虎", "马": return "喜欢势均力敌的吸引"
    case "兔", "羊", "猪": return "用温柔与体贴表达爱意"
    case "龙", "鸡": return "在感情里也有主见与标准"
    case "蛇": return "不轻易动心但一旦投入极深"
    default: return "重视双向奔赴"
    }
  }

  private static func mbtiLoveKeyword(_ mbti: String) -> String {
    if mbti.contains("F") { return "把感受放在关系首位" }
    if mbti.contains("T") { return "更看重相处中的默契与边界" }
    return "需要被理解也被尊重"
  }

  private static func constellationCareerKeyword(_ sign: MagicFaceAstroEngine.Constellation) -> String {
    switch sign {
    case .baiyang, .shizi, .sheshou: return "开拓、销售、创业或公共表达"
    case .jinniu, .chunv, .mojie: return "财务、运营、品质管理与专业技术"
    case .shuangzi, .tiancheng, .shuiping: return "传播、咨询、设计与人际协调"
    case .juxie, .tianxie, .shuangyu: return "心理、内容、研究与人文关怀"
    }
  }

  private static func zodiacCareerKeyword(_ animal: String) -> String {
    switch animal {
    case "鼠", "猴": return "善于在变化中捕捉机会"
    case "牛", "狗": return "适合需要耐力与信用的岗位"
    case "虎", "龙": return "适合带队或独当一面"
    case "兔", "羊", "猪": return "擅长服务、美学与协作型工作"
    case "蛇", "鸡": return "适合策划、分析与精细执行"
    case "马": return "适合快节奏、多线并进的环境"
    default: return "稳扎稳打更易出成绩"
    }
  }

  private static func mbtiCareerKeyword(_ mbti: String) -> String {
    if mbti.contains("J") { return "有规划、能扛责的角色更能发挥所长" }
    if mbti.contains("P") { return "弹性高、创意足的项目更能激发状态" }
    return "找到能持续学习的赛道尤为重要"
  }

  private static func wuxingCareerKeyword(_ wx: String) -> String {
    switch wx {
    case "木": return "拓展人脉与长期布局"
    case "火": return "公众表达与品牌能见度"
    case "土": return "沉淀专业与积累口碑"
    case "金": return "规则梳理与效率提升"
    case "水": return "灵活变通与跨界整合"
    default: return "平衡节奏与方向"
    }
  }

  private static func constellationFamilyKeyword(_ sign: MagicFaceAstroEngine.Constellation) -> String {
    switch sign {
    case .baiyang, .shizi, .sheshou: return "愿意为家人遮风挡雨"
    case .jinniu, .chunv, .mojie: return "重视物质保障与生活秩序"
    case .shuangzi, .tiancheng, .shuiping: return "是家里的气氛担当与沟通桥梁"
    case .juxie, .tianxie, .shuangyu: return "对家人有强烈的保护与牵挂"
    }
  }

  private static func bloodTraitKeyword(_ blood: MagicFaceBloodType) -> String {
    switch blood {
    case .a: return "细致有序"
    case .b: return "随性创意"
    case .o: return "果敢务实"
    case .ab: return "理性多面"
    }
  }

  private static func bloodOuterKeyword(_ blood: MagicFaceBloodType) -> String {
    switch blood {
    case .a: return "礼貌克制"
    case .b: return "洒脱自然"
    case .o: return "自信明快"
    case .ab: return "冷静疏离"
    }
  }

  private static func bloodLoveKeyword(_ blood: MagicFaceBloodType) -> String {
    switch blood {
    case .a: return "需要细水长流的安全感"
    case .b: return "讨厌被束缚、喜欢轻松相处"
    case .o: return "欣赏直接坦诚的相处模式"
    case .ab: return "重视精神契合与独立空间"
    }
  }

  private static func bloodFamilyKeyword(_ blood: MagicFaceBloodType) -> String {
    switch blood {
    case .a: return "习惯把照顾家人当作责任"
    case .b: return "用幽默与陪伴化解家庭压力"
    case .o: return "乐于为家庭承担决策与开支"
    case .ab: return "在亲情里保持适度距离与尊重"
    }
  }

  private static func zodiacFamilyKeyword(_ animal: String) -> String {
    switch animal {
    case "鼠", "猴": return "善于活跃家庭气氛"
    case "牛", "狗": return "是家人信赖的靠山"
    case "虎", "龙": return "有保护家人的担当"
    case "兔", "羊", "猪": return "细腻照顾家人情绪"
    case "蛇", "鸡": return "默默为家庭谋划长远"
    case "马": return "喜欢带家人体验新生活"
    default: return "重视亲情纽带"
    }
  }

  public static func snapshot(
    profile: MagicFaceUserProfile,
    bazi: MagicFaceAPIClient.BaziResponse?
  ) -> MagicFacePersonalProfileSnapshot {
    let sign = MagicFaceAstroEngine.constellation(for: profile.birthDate)
    let animal = zodiacAnimal(from: bazi) ?? "—"
    let mbtiText = profile.mbti?.trimmingCharacters(in: .whitespacesAndNewlines)
    let normalizedMBTI = (mbtiText?.isEmpty == false) ? mbtiText : nil
    return MagicFacePersonalProfileSnapshot(
      constellationName: sign.displayName,
      constellationSummary: constellationSummary(for: sign),
      zodiacAnimal: animal,
      zodiacSummary: animal == "—" ? "完善出生信息并排盘后，可显示农历生肖解读。" : zodiacSummary(for: animal),
      mbti: normalizedMBTI,
      mbtiSummary: normalizedMBTI.flatMap { mbtiSummary(for: $0) },
      bazi: bazi
    )
  }

  public static func enrich(
    _ report: MagicFaceSingleFaceReport,
    profile: MagicFaceUserProfile?,
    apiBaseURL: String
  ) async -> MagicFaceSingleFaceReport {
    guard let profile else { return report }
    var bazi: MagicFaceAPIClient.BaziResponse?
    let df = DateFormatter()
    df.dateFormat = "yyyy-MM-dd"
    let client = MagicFaceAPIClient(baseURL: apiBaseURL)
    bazi = try? await client.fetchBazi(
      birthDate: df.string(from: profile.birthDate),
      birthTime: profile.baziBirthTimeString(),
      gender: profile.gender?.rawValue
    )
    let snapshot = snapshot(profile: profile, bazi: bazi)
    return report.withPersonalProfile(snapshot)
  }
}
