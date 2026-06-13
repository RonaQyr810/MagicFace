import SwiftUI

/// 单人面相报告 — 展示面相特征与个人档案（星座、属相、MBTI、八字）。
public struct MagicFaceSingleReportView: View {
  let report: MagicFaceSingleFaceReport
  let apiBaseURL: String?
  let onRetake: () -> Void

  @State private var personalProfile: MagicFacePersonalProfileSnapshot?
  @State private var loadingPersonalProfile = false

  public init(
    report: MagicFaceSingleFaceReport,
    apiBaseURL: String? = nil,
    onRetake: @escaping () -> Void
  ) {
    self.report = report
    self.apiBaseURL = apiBaseURL
    self.onRetake = onRetake
    _personalProfile = State(initialValue: report.personalProfile)
  }

  public var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        backBar
        header
        personalProfileBlock
        faceImagesBlock
        poeticFeaturesBlock
        matchSuggestionsBlock
        metricRow
        personalityBlock
        bloodTypeBlock
        traitsBlock
        disclaimer
        Button("重新分析", action: onRetake)
          .buttonStyle(MagicFaceSecondaryButtonStyle())
          .frame(maxWidth: .infinity)
      }
      .padding(20)
    }
    .magicFacePageBackground()
    .toolbar(.hidden, for: .navigationBar)
    .toolbar(.hidden, for: .tabBar)
    .task {
      await loadPersonalProfileIfNeeded()
    }
  }

  private func loadPersonalProfileIfNeeded() async {
    guard personalProfile == nil else { return }
    guard let profile = MagicFaceUserProfileStore.load() else { return }
    if let apiBaseURL {
      loadingPersonalProfile = true
      defer { loadingPersonalProfile = false }
      let enriched = await MagicFacePersonalProfileAnalysis.enrich(
        report,
        profile: profile,
        apiBaseURL: apiBaseURL
      )
      personalProfile = enriched.personalProfile
    } else {
      personalProfile = MagicFacePersonalProfileAnalysis.snapshot(profile: profile, bazi: nil)
    }
  }

  private var backBar: some View {
    Button(action: onRetake) {
      HStack(spacing: 2) {
        Text("‹")
          .font(.system(size: 28, weight: .medium))
        Text("返回")
          .font(.system(size: 17))
      }
      .foregroundColor(MagicFaceTheme.textPrimary)
    }
    .buttonStyle(.plain)
    .padding(.bottom, 4)
  }

  private var header: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text("您的用户画像")
        .font(.title2.bold())
      Text(report.faceShape)
        .font(.title3)
        .foregroundColor(MagicFaceTheme.purple)
    }
  }

  @ViewBuilder
  private var personalProfileBlock: some View {
    if loadingPersonalProfile {
      VStack(alignment: .leading, spacing: 8) {
        Text("个人档案").font(.headline)
        HStack(spacing: 8) {
          ProgressView()
          Text("加载星座、属相与八字…")
            .font(.footnote)
            .foregroundColor(MagicFaceTheme.textMuted)
        }
      }
      .magicFaceCard()
    } else if let profile = personalProfile {
      VStack(alignment: .leading, spacing: 16) {
        Text("个人档案").font(.headline)
        HStack(spacing: 8) {
          profileTag("星座", profile.constellationName)
          if profile.zodiacAnimal != "—" {
            profileTag("属相", profile.zodiacAnimal)
          }
          if let mbti = profile.mbti {
            profileTag("MBTI", mbti)
          }
        }
        personalSection(title: "星座分析", body: profile.constellationSummary)
        if profile.zodiacAnimal != "—" {
          personalSection(
            title: "属\(profile.zodiacAnimal) · 生肖解读",
            body: profile.zodiacSummary
          )
        }
        if let mbtiSummary = profile.mbtiSummary, let mbti = profile.mbti {
          personalSection(title: "MBTI · \(mbti)", body: mbtiSummary)
        }
        if let bazi = profile.bazi {
          Divider()
          Text("生辰八字").font(.subheadline.weight(.semibold))
          MagicFaceBaziCardView(bazi: bazi)
        }
      }
      .magicFaceCard()
    } else if MagicFaceUserProfileStore.load() == nil {
      VStack(alignment: .leading, spacing: 8) {
        Text("个人档案").font(.headline)
        Text("完善出生日期、时间与 MBTI 后，报告将自动加入星座、属相、八字与 MBTI 解读。")
          .font(.footnote)
          .foregroundColor(MagicFaceTheme.textMuted)
      }
      .magicFaceCard()
    }
  }

  private func profileTag(_ label: String, _ value: String) -> some View {
    VStack(spacing: 2) {
      Text(value)
        .font(.subheadline.bold())
        .foregroundColor(MagicFaceTheme.purple)
      Text(label)
        .font(.caption2)
        .foregroundColor(MagicFaceTheme.textMuted)
    }
    .padding(.horizontal, 12)
    .padding(.vertical, 8)
    .background(MagicFaceTheme.lavenderBg)
    .cornerRadius(10)
  }

  private func personalSection(title: String, body: String) -> some View {
    VStack(alignment: .leading, spacing: 6) {
      Text(title)
        .font(.subheadline.weight(.semibold))
      Text(body)
        .font(.footnote)
        .foregroundColor(MagicFaceTheme.textPrimary.opacity(0.85))
    }
  }

  @ViewBuilder
  private var faceImagesBlock: some View {
    if let front = report.frontImage {
      MagicFaceAnnotatedImageView(
        image: front,
        regions: report.frontAnnotations,
        title: "正脸扫描 · 特征点位"
      )
    }
    if let side = report.sideImage {
      MagicFaceAnnotatedImageView(
        image: side,
        regions: report.sideAnnotations,
        title: "侧脸扫描 · 轮廓点位"
      )
    } else if report.frontImage != nil, !report.sideAnnotations.isEmpty {
      MagicFaceAnnotatedImageView(
        image: report.frontImage!,
        regions: report.sideAnnotations,
        title: "侧面轮廓 · 推导标注"
      )
    }
  }

  private var poeticFeaturesBlock: some View {
    Group {
      if !report.poeticFeatures.isEmpty {
        VStack(alignment: .leading, spacing: 12) {
          Text("相学特征解读").font(.headline)
          ForEach(report.poeticFeatures) { feat in
            VStack(alignment: .leading, spacing: 6) {
              HStack {
                Text(feat.category)
                  .font(.caption2.weight(.medium))
                  .padding(.horizontal, 8)
                  .padding(.vertical, 4)
                  .background(MagicFaceTheme.lavenderBg)
                  .cornerRadius(6)
                Text(feat.name)
                  .font(.subheadline.bold())
                  .foregroundColor(MagicFaceTheme.purple)
              }
              Text(feat.personality)
                .font(.footnote)
                .foregroundColor(MagicFaceTheme.textPrimary.opacity(0.85))
            }
            .padding(.vertical, 4)
          }
        }
        .magicFaceCard()
      }
    }
  }

  private var matchSuggestionsBlock: some View {
    Group {
      if !report.matchSuggestions.isEmpty {
        VStack(alignment: .leading, spacing: 10) {
          Text("适配面相建议").font(.headline)
          ForEach(report.matchSuggestions) { item in
            VStack(alignment: .leading, spacing: 4) {
              Text(item.title)
                .font(.subheadline.weight(.semibold))
              Text(item.reason)
                .font(.footnote)
                .foregroundColor(MagicFaceTheme.textMuted)
            }
            .padding(.vertical, 6)
            if item.id != report.matchSuggestions.last?.id {
              Divider()
            }
          }
        }
        .magicFaceCard()
      }
    }
  }

  private var metricRow: some View {
    HStack(spacing: 10) {
      metricPill("天庭地格", report.realmSummary)
      metricPill("格局", report.layoutSummary)
      metricPill("特征", "\(report.traitItems.count) 项")
    }
  }

  private func metricPill(_ label: String, _ value: String) -> some View {
    VStack(spacing: 4) {
      Text(value).font(.subheadline.bold()).multilineTextAlignment(.center)
      Text(label).font(.caption2).foregroundColor(MagicFaceTheme.textMuted)
    }
    .frame(maxWidth: .infinity)
    .padding(.vertical, 12)
    .background(MagicFaceTheme.surface)
    .cornerRadius(12)
  }

  private var personalityBlock: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text("性格摘要").font(.headline)
      Text(report.personalitySummary)
        .font(.subheadline)
        .foregroundColor(MagicFaceTheme.textPrimary.opacity(0.85))
    }
    .magicFaceCard()
  }

  @ViewBuilder
  private var bloodTypeBlock: some View {
    if let bloodType = MagicFaceUserProfileStore.load()?.bloodType {
      let analysis = MagicFaceBloodType.personalityReport(for: bloodType, faceShape: report.faceShape)
      VStack(alignment: .leading, spacing: 12) {
        HStack {
          Text("血型性格分析").font(.headline)
          Spacer()
          Text(bloodType.displayName)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(MagicFaceTheme.lavenderBg)
            .cornerRadius(8)
        }
        Text(analysis.title)
          .font(.subheadline.bold())
          .foregroundColor(MagicFaceTheme.purple)
        Text(analysis.summary)
          .font(.footnote)
          .foregroundColor(MagicFaceTheme.textPrimary.opacity(0.85))
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 56), spacing: 6)], spacing: 6) {
          ForEach(analysis.traits, id: \.self) { trait in
            Text(trait)
              .font(.caption2)
              .padding(.horizontal, 8)
              .padding(.vertical, 4)
              .frame(maxWidth: .infinity)
              .background(MagicFaceTheme.lavenderBg)
              .cornerRadius(6)
          }
        }
        VStack(alignment: .leading, spacing: 6) {
          Text("优势：\(analysis.strengths)")
          Text("留意：\(analysis.cautions)")
          Text(analysis.faceBlend)
        }
        .font(.footnote)
        .foregroundColor(MagicFaceTheme.textMuted)
      }
      .magicFaceCard()
    }
  }

  private var traitsBlock: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text("激活特征（\(report.traitItems.count)/34）").font(.headline)
      if report.traitItems.isEmpty {
        Text("暂无显著特征，请尝试更清晰的正脸照片。")
          .font(.footnote)
          .foregroundColor(MagicFaceTheme.textMuted)
      } else {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 8)], spacing: 8) {
          ForEach(report.traitItems) { item in
            HStack(spacing: 6) {
              Text("#\(item.id)")
                .font(.caption2.monospacedDigit())
                .foregroundColor(MagicFaceTheme.purple)
              Text(item.name)
                .font(.caption)
                .lineLimit(2)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(MagicFaceTheme.lavenderBg)
            .cornerRadius(8)
          }
        }
      }
    }
    .magicFaceCard()
  }

  private var disclaimer: some View {
    Text("本分析基于传统相学参考与几何比例，仅供娱乐与文化探索，不代表现代科学或医学结论。")
      .font(.caption2)
      .foregroundColor(MagicFaceTheme.textMuted)
  }
}

public struct MagicFaceSingleFaceReport: Identifiable {
  public struct TraitItem: Identifiable {
    public let id: Int
    public let name: String
  }

  public struct PoeticFeatureItem: Identifiable {
    public let id: String
    public let name: String
    public let category: String
    public let personality: String
  }

  public struct MatchSuggestionItem: Identifiable {
    public let id: String
    public let title: String
    public let reason: String
  }

  public var id: String { profileId ?? faceShape }
  public var profileId: String?
  public var faceShape: String
  /// 天庭 / 人庭 / 地格比例摘要
  public var realmSummary: String
  /// 面相格局（原五官分段均衡度）
  public var layoutSummary: String
  public var personalitySummary: String
  public var activeTraits: [String]
  public var traitItems: [TraitItem]
  public var poeticFeatures: [PoeticFeatureItem]
  public var matchSuggestions: [MatchSuggestionItem]
  public var frontImage: UIImage?
  public var sideImage: UIImage?
  public var frontAnnotations: [AnnotationRegion]
  public var sideAnnotations: [AnnotationRegion]
  public var personalProfile: MagicFacePersonalProfileSnapshot?

  public func withPersonalProfile(_ snapshot: MagicFacePersonalProfileSnapshot?) -> MagicFaceSingleFaceReport {
    var copy = self
    copy.personalProfile = snapshot
    return copy
  }

  public static func from(profile: MagicFaceCompatibilityEngine.FaceProfile) -> MagicFaceSingleFaceReport {
    let m = profile.metrics
    let d = profile.dimensions
    let personality: String = {
      switch d.faceShape {
      case .A: return "亲和力高、重情感，善于营造温暖氛围。"
      case .B: return "决断力强、重规则，是秩序与责任的捍卫者。"
      case .C: return "思维敏捷、善沟通，理想主义与敏感并存。"
      }
    }()
    let traits = m.activeTraits.isEmpty ? [m.faceShapeName] : m.activeTraits
    return MagicFaceSingleFaceReport(
      profileId: profile.userId,
      faceShape: m.faceShapeName,
      realmSummary: MagicFaceRealmFormat.compact(m.courtRatios),
      layoutSummary: m.eyeSegmentRatios.count >= 5 ? "均衡" : "—",
      personalitySummary: personality,
      activeTraits: traits,
      traitItems: traits.enumerated().map { TraitItem(id: $0.offset + 1, name: $0.element) },
      poeticFeatures: [],
      matchSuggestions: [],
      frontImage: nil,
      sideImage: nil,
      frontAnnotations: [],
      sideAnnotations: [],
      personalProfile: nil
    )
  }

  public static func from(analysis: MagicFaceAPIClient.SingleAnalysisResponse) -> MagicFaceSingleFaceReport {
    let items = analysis.traits.map { TraitItem(id: $0.id, name: $0.name) }
    return MagicFaceSingleFaceReport(
      profileId: analysis.profileId,
      faceShape: analysis.faceShapeName,
      realmSummary: MagicFaceRealmFormat.compact(analysis.courtRatios),
      layoutSummary: analysis.eyeSegmentRatios.count >= 5 ? "均衡" : "—",
      personalitySummary: analysis.personalitySummary,
      activeTraits: items.map(\.name),
      traitItems: items,
      poeticFeatures: (analysis.poeticFeatures ?? []).map {
        PoeticFeatureItem(id: $0.key, name: $0.name, category: $0.category, personality: $0.personality)
      },
      matchSuggestions: (analysis.matchSuggestions ?? []).map {
        MatchSuggestionItem(id: $0.title, title: $0.title, reason: $0.reason)
      },
      frontImage: nil,
      sideImage: nil,
      frontAnnotations: [],
      sideAnnotations: [],
      personalProfile: nil
    )
  }

  public static func from(
    visual: MagicFaceAPIClient.VisualAnalysisResponse,
    frontImage: UIImage,
    sideImage: UIImage? = nil,
    sideVisual: MagicFaceAPIClient.VisualAnalysisResponse? = nil
  ) -> MagicFaceSingleFaceReport {
    let items = visual.traits.map { TraitItem(id: $0.id, name: $0.name) }
    return MagicFaceSingleFaceReport(
      profileId: visual.profileId,
      faceShape: visual.faceShapeName,
      realmSummary: "—",
      layoutSummary: "—",
      personalitySummary: visual.personalitySummary,
      activeTraits: items.map(\.name),
      traitItems: items,
      poeticFeatures: (visual.poeticFeatures ?? []).map {
        PoeticFeatureItem(id: $0.key, name: $0.name, category: $0.category, personality: $0.personality)
      },
      matchSuggestions: (visual.matchSuggestions ?? []).map {
        MatchSuggestionItem(id: $0.title, title: $0.title, reason: $0.reason)
      },
      frontImage: frontImage,
      sideImage: sideImage,
      frontAnnotations: mapRegions(visual.annotations?.front),
      sideAnnotations: mapRegions(
        sideVisual?.annotations?.profile ?? visual.annotations?.profile
      ),
      personalProfile: nil
    )
  }

  private static func mapRegions(_ dtos: [MagicFaceAPIClient.AnnotationRegionDTO]?) -> [AnnotationRegion] {
    (dtos ?? []).map { dto in
      AnnotationRegion(
        id: dto.id,
        label: dto.label,
        color: dto.color,
        points: dto.points.map { AnnotationPoint(x: $0.x, y: $0.y) },
        draw: dto.draw,
        centroid: dto.centroid.map { AnnotationPoint(x: $0.x, y: $0.y) }
      )
    }
  }

  public static func demo() -> MagicFaceSingleFaceReport {
    MagicFaceSingleFaceReport(
      profileId: nil,
      faceShape: "鹅蛋脸",
      realmSummary: "天33/人34/地33",
      layoutSummary: "格局均衡",
      personalitySummary: "亲和力与包容力突出，适合情感供给型角色。",
      activeTraits: ["下颌圆润", "眼裂较长", "唇体饱满"],
      traitItems: [
        TraitItem(id: 2, name: "下颌圆润"),
        TraitItem(id: 16, name: "眼裂较长"),
        TraitItem(id: 26, name: "唇体饱满"),
      ],
      poeticFeatures: [
        PoeticFeatureItem(id: "willow_brow", name: "柳叶眉", category: "眉", personality: "细腻敏感、审美出众，善解人意。"),
        PoeticFeatureItem(id: "garlic_nose", name: "蒜头鼻", category: "鼻", personality: "厚道务实、重义气，人缘较旺。"),
      ],
      matchSuggestions: [
        MatchSuggestionItem(id: "1", title: "宜配 悬胆鼻", reason: "悬胆厚德、圆润有肉，最能中和锐利鼻型的多疑与计较。"),
      ],
      frontImage: nil,
      sideImage: nil,
      frontAnnotations: [],
      sideAnnotations: [],
      personalProfile: MagicFacePersonalProfileAnalysis.snapshot(
        profile: MagicFaceUserProfile(
          nickname: "演示",
          gender: .female,
          birthDate: {
            var c = Calendar.current.dateComponents([.year, .month, .day], from: Date())
            c.year = 1995
            c.month = 8
            c.day = 15
            return Calendar.current.date(from: c) ?? Date()
          }(),
          mbti: "INFJ"
        ),
        bazi: nil
      )
    )
  }
}

/// 天庭 / 人庭 / 地格文案格式化。
enum MagicFaceRealmFormat {
  static func compact(_ ratios: [Double]) -> String {
    let labels = ["天", "人", "地"]
    return zip(labels, ratios.prefix(3)).map { label, ratio in
      "\(label)\(Int(ratio * 100))"
    }.joined(separator: "/")
  }

  static func detailed(_ ratios: [Double]) -> String {
    let labels = ["天庭", "人庭", "地格"]
    return zip(labels, ratios.prefix(3)).map { label, ratio in
      "\(label) \(Int(ratio * 100))%"
    }.joined(separator: " · ")
  }
}
