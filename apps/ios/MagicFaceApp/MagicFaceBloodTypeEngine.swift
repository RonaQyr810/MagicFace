import Foundation

/// 每日运势 — 综合档案已知信息（生肖、星座、MBTI、血型、八字、五行）与当日日期的娱乐向参考。
public enum MagicFaceDailyFortuneEngine {

  public struct CategoryScore: Identifiable, Sendable {
    public var id: String { name }
    public var name: String
    public var stars: Int
  }

  public struct DailyFortune: Sendable {
    public var date: Date
    public var headline: String
    public var summary: String
    /// 本次运势参考了哪些维度，如「综合 生肖 · 星座 · MBTI · 血型 · 八字」
    public var basis: String
    public var overallStars: Int
    public var luckyColor: String
    public var luckyNumber: Int
    public var categories: [CategoryScore]
  }

  private static let headlines = [
    "顺势而为，小步快跑",
    "静心蓄力，厚积薄发",
    "贵人相助，把握契机",
    "稳中求进，不宜冒进",
    "灵感涌现，宜创宜变",
    "以柔克刚，沟通为上",
    "专注当下，事半功倍",
  ]

  private static let summaries = [
    "整体气场平和，适合处理积压事务，午后效率更高。",
    "情感与事业均有温和助力，主动表达想法易获回应。",
    "财运平稳，宜守不宜攻，小额进账可期。",
    "注意劳逸结合，晚间适合放松身心、整理思绪。",
    "人际互动顺畅，旧友联络或带来意外好消息。",
    "创意与执行力兼备，适合推进搁置已久的计划。",
    "保持耐心与节奏感，细节处的用心会带来回报。",
  ]

  private static let colors = ["薰衣草紫", "晨曦金", "青瓷绿", "珊瑚粉", "雾霭蓝", "琥珀橙", "月白"]

  private static let wuxingColors = ["木": "青瓷绿", "火": "珊瑚粉", "土": "晨曦金", "金": "月白", "水": "雾霭蓝"]

  public static func fortune(
    for date: Date = Date(),
    input: MagicFacePersonalProfileAnalysis.AstroProfileInput,
    bazi: MagicFaceAPIClient.BaziResponse? = nil,
    calendar: Calendar = .current
  ) -> DailyFortune {
    let seed = makeSeed(date: date, input: input, bazi: bazi, calendar: calendar)
    let headline = pick(headlines, seed: seed)
    let summary = buildSummary(seed: seed, input: input, bazi: bazi)
    let basis = buildBasis(input: input, bazi: bazi)
    let overall = stars(seed: seed, offset: 0)

    return DailyFortune(
      date: date,
      headline: headline,
      summary: summary,
      basis: basis,
      overallStars: overall,
      luckyColor: luckyColor(seed: seed, bazi: bazi),
      luckyNumber: 1 + Int(seed % 9),
      categories: categoryScores(seed: seed, input: input, bazi: bazi)
    )
  }

  public static func fortune(
    for date: Date = Date(),
    profile: MagicFaceUserProfile,
    bazi: MagicFaceAPIClient.BaziResponse? = nil,
    calendar: Calendar = .current
  ) -> DailyFortune {
    fortune(
      for: date,
      input: .from(profile: profile),
      bazi: bazi,
      calendar: calendar
    )
  }

  // MARK: - Seed

  private static func mix(_ seed: inout UInt64, _ value: UInt64) {
    seed ^= value &+ 0x9E37_79B9_7F4A_7C15
    seed = (seed << 13) | (seed >> 51)
  }

  private static func mixHash(_ seed: inout UInt64, _ hash: Int) {
    mix(&seed, UInt64(bitPattern: Int64(truncatingIfNeeded: hash)))
  }

  private static func mixText(_ seed: inout UInt64, _ text: String) {
    mixHash(&seed, text.hashValue)
  }

  private static func makeSeed(
    date: Date,
    input: MagicFacePersonalProfileAnalysis.AstroProfileInput,
    bazi: MagicFaceAPIClient.BaziResponse?,
    calendar: Calendar
  ) -> UInt64 {
    let dayKey = calendar.dateComponents([.year, .month, .day], from: date)
    var seed: UInt64 = 0
    var dayPart = UInt64(dayKey.year ?? 0)
    dayPart = dayPart &* 10_000 &+ UInt64(dayKey.month ?? 0) &* 100 &+ UInt64(dayKey.day ?? 0)
    mix(&seed, dayPart)

    if let birthDate = input.birthDate {
      let birthKey = calendar.dateComponents([.month, .day], from: birthDate)
      var birthPart = UInt64(birthKey.month ?? 0) &* 31 &+ UInt64(birthKey.day ?? 0)
      mix(&seed, birthPart)
    }
    if let animal = input.effectiveZodiac(bazi: bazi) {
      mixText(&seed, animal)
    }
    if let sign = input.effectiveConstellation(bazi: bazi) {
      mixText(&seed, sign.rawValue)
    }
    if let mbti = normalizedMBTI(input.mbti) {
      mixText(&seed, mbti)
    }
    if let blood = input.bloodType {
      mixText(&seed, blood.rawValue)
    }
    if let bazi {
      mixText(&seed, bazi.dayMaster)
      if let ln = bazi.currentLiuNian {
        mix(&seed, UInt64(ln.year) &* 7)
        mixText(&seed, ln.ganZhi)
      }
      if let xy = bazi.xiYongShen {
        mixText(&seed, xy.favorable.joined(separator: ""))
        mixText(&seed, xy.unfavorable.joined(separator: ""))
      }
      mixText(&seed, bazi.dayMasterWuxing)
    }
    return seed
  }

  // MARK: - Summary

  private static func buildSummary(
    seed: UInt64,
    input: MagicFacePersonalProfileAnalysis.AstroProfileInput,
    bazi: MagicFaceAPIClient.BaziResponse?
  ) -> String {
    var tips: [String] = [pick(summaries, seed: seed, offset: 3)]

    if let bazi, let ln = bazi.currentLiuNian {
      tips.append("流年【\(ln.ganZhi)】带来\(liuNianDailyKeyword(ln.ganZhi))的能量基调")
    }
    if let wx = bazi?.dayMasterWuxing {
      tips.append("\(wx)日主宜\(wuxingDailyKeyword(wx))，顺势而为更易见成效")
    }
    if let animal = input.effectiveZodiac(bazi: bazi) {
      tips.append("生肖\(animal)今日\(zodiacDailyKeyword(animal))")
    }
    if let sign = input.effectiveConstellation(bazi: bazi) {
      tips.append("\(sign.displayName)\(constellationDailyKeyword(sign))")
    }
    if let mbti = normalizedMBTI(input.mbti) {
      tips.append("\(mbti) 型人\(mbtiDailyKeyword(mbti))")
    }
    if let blood = input.bloodType {
      tips.append("\(blood.displayName)血型\(bloodDailyKeyword(blood))")
    }
    if let xy = bazi?.xiYongShen, !xy.favorable.isEmpty {
      let favor = xy.favorable.joined(separator: "、")
      tips.append("命局喜\(favor)，可多亲近相应颜色与节奏")
    }

    let base = tips[0]
    let extra = tips.dropFirst().prefix(3)
    guard !extra.isEmpty else { return base }
    return base + extra.map { "，\($0)" }.joined() + "。"
  }

  private static func buildBasis(
    input: MagicFacePersonalProfileAnalysis.AstroProfileInput,
    bazi: MagicFaceAPIClient.BaziResponse?
  ) -> String {
    var tags: [String] = []
    if input.effectiveZodiac(bazi: bazi) != nil { tags.append("生肖") }
    if input.effectiveConstellation(bazi: bazi) != nil { tags.append("星座") }
    if normalizedMBTI(input.mbti) != nil { tags.append("MBTI") }
    if input.bloodType != nil { tags.append("血型") }
    if bazi != nil {
      tags.append("八字")
      if bazi?.wuxingAnalysis != nil || bazi?.dayMasterWuxing.isEmpty == false {
        tags.append("五行")
      }
    }
    if tags.isEmpty { return "通用参考" }
    return "综合 " + tags.joined(separator: " · ")
  }

  // MARK: - Categories

  private static func categoryScores(
    seed: UInt64,
    input: MagicFacePersonalProfileAnalysis.AstroProfileInput,
    bazi: MagicFaceAPIClient.BaziResponse?
  ) -> [CategoryScore] {
    var loveOffset = 1
    var careerOffset = 2
    var wealthOffset = 3
    var healthOffset = 4

    if input.bloodType != nil { loveOffset += 11 }
    if input.effectiveConstellation(bazi: bazi) != nil { loveOffset += 7 }
    if normalizedMBTI(input.mbti) != nil { careerOffset += 13 }
    if input.effectiveZodiac(bazi: bazi) != nil { careerOffset += 5 }
    if bazi != nil { wealthOffset += 19 }
    if let wx = bazi?.dayMasterWuxing, !wx.isEmpty { wealthOffset += abs(wx.hashValue % 5) }
    if input.effectiveZodiac(bazi: bazi) != nil { healthOffset += 9 }
    if bazi?.currentLiuNian != nil { healthOffset += 3 }

    return [
      CategoryScore(name: "爱情", stars: stars(seed: seed, offset: loveOffset)),
      CategoryScore(name: "事业", stars: stars(seed: seed, offset: careerOffset)),
      CategoryScore(name: "财运", stars: stars(seed: seed, offset: wealthOffset)),
      CategoryScore(name: "健康", stars: stars(seed: seed, offset: healthOffset)),
    ]
  }

  // MARK: - Helpers

  private static func normalizedMBTI(_ raw: String?) -> String? {
    let mbti = raw?.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() ?? ""
    return mbti.count == 4 ? mbti : nil
  }

  private static func pick<T>(_ list: [T], seed: UInt64, offset: UInt64 = 0) -> T {
    let index = Int((seed &+ offset) % UInt64(list.count))
    return list[index]
  }

  private static func stars(seed: UInt64, offset: Int) -> Int {
    2 + Int((seed &+ UInt64(offset) &* 17) % 4)
  }

  private static func luckyColor(seed: UInt64, bazi: MagicFaceAPIClient.BaziResponse?) -> String {
    if let favor = bazi?.xiYongShen?.favorable.first, let color = wuxingColors[favor] {
      return color
    }
    if let wx = bazi?.dayMasterWuxing, let color = wuxingColors[wx] {
      return color
    }
    return pick(colors, seed: seed, offset: 1)
  }

  // MARK: - 每日关键词（娱乐向）

  private static func liuNianDailyKeyword(_ ganZhi: String) -> String {
    let zhi = ganZhi.last.map(String.init) ?? ""
    switch zhi {
    case "子", "亥": return "流动变通"
    case "寅", "卯": return "生长开拓"
    case "巳", "午": return "活跃表达"
    case "申", "酉": return "收敛精进"
    case "辰", "戌", "丑", "未": return "沉淀调整"
    default: return "平稳过渡"
    }
  }

  private static func wuxingDailyKeyword(_ wx: String) -> String {
    switch wx {
    case "木": return "向上生长、主动联络"
    case "火": return "热情表达、把握契机"
    case "土": return "稳扎稳打、夯实基础"
    case "金": return "果断取舍、聚焦要事"
    case "水": return "灵活迂回、倾听内省"
    default: return "顺势而为"
    }
  }

  private static func zodiacDailyKeyword(_ animal: String) -> String {
    switch animal {
    case "鼠": return "机敏应变，留意细节处的机遇"
    case "牛": return "宜守不宜攻，按计划推进更稳"
    case "虎": return "气势充沛，适合牵头或表态"
    case "兔": return "以柔克刚，沟通比硬碰硬更有效"
    case "龙": return "舞台感强，宜展示成果与想法"
    case "蛇": return "直觉敏锐，重大决定可多观察"
    case "马": return "行动力强，但需控制节奏避免过劳"
    case "羊": return "人情温暖，适合维系亲密关系"
    case "猴": return "脑筋灵活，适合头脑风暴与变通"
    case "鸡": return "效率在线，清单式工作事半功倍"
    case "狗": return "守信负责，承诺之事宜当日兑现"
    case "猪": return "心态宽和，宜犒劳自己、分享善意"
    default: return "保持本色即可"
    }
  }

  private static func constellationDailyKeyword(_ sign: MagicFaceAstroEngine.Constellation) -> String {
    switch sign {
    case .baiyang, .shizi, .sheshou: return "适合主动出击，午后行动力更强"
    case .jinniu, .chunv, .mojie: return "宜稳扎稳打，把细节做到位"
    case .shuangzi, .tiancheng, .shuiping: return "社交与信息流通顺畅，多交流有益"
    case .juxie, .tianxie, .shuangyu: return "情绪细腻，宜给自己留出独处时间"
    }
  }

  private static func mbtiDailyKeyword(_ mbti: String) -> String {
    let t = mbti.uppercased()
    if t.hasPrefix("E") && t.contains("J") { return "适合牵头组织与对外推进" }
    if t.hasPrefix("E") && t.contains("P") { return "即兴发挥空间大，多走动更顺" }
    if t.hasPrefix("I") && t.contains("N") { return "宜深度思考，灵感常在安静时出现" }
    if t.hasPrefix("I") && t.contains("S") { return "专注执行单项任务效率更高" }
    if t.contains("T") { return "理性分析占优，适合做判断与取舍" }
    if t.contains("F") { return "共情力在线，关怀他人也滋养自己" }
    return "按自身节奏安排即可"
  }

  private static func bloodDailyKeyword(_ blood: MagicFaceBloodType) -> String {
    switch blood {
    case .a: return "细致周全，宜提前规划、避免临时赶工"
    case .b: return "灵感活跃，可尝试新方法但忌过度发散"
    case .o: return "自信果断，适合拍板与带头行动"
    case .ab: return "理性与感性并存，重大决定宜留缓冲"
    }
  }
}
