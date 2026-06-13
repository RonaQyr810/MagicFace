import SwiftUI

// MARK: - 面板容器

struct MagicFaceAstroPanel<Content: View>: View {
  let title: String
  var subtitle: String? = nil
  var isExpanded: Binding<Bool>? = nil
  @ViewBuilder var content: () -> Content

  private var expanded: Bool {
    isExpanded?.wrappedValue ?? true
  }

  var body: some View {
    VStack(alignment: .leading, spacing: expanded ? 16 : 0) {
      Group {
        if let isExpanded {
          Button {
            withAnimation(.easeInOut(duration: 0.22)) {
              isExpanded.wrappedValue.toggle()
            }
          } label: {
            panelHeader(showChevron: true)
          }
          .buttonStyle(.plain)
        } else {
          panelHeader(showChevron: false)
        }
      }

      if expanded {
        content()
          .transition(.opacity.combined(with: .move(edge: .top)))
      }
    }
    .padding(18)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(MagicFaceTheme.surface)
    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    .shadow(color: MagicFaceTheme.purpleDeep.opacity(0.08), radius: 12, y: 4)
  }

  private func panelHeader(showChevron: Bool) -> some View {
    HStack(spacing: 10) {
      VStack(alignment: .leading, spacing: 4) {
        Text(title)
          .font(.headline)
          .foregroundColor(MagicFaceTheme.textPrimary)
        if let subtitle {
          Text(subtitle)
            .font(.caption)
            .foregroundColor(MagicFaceTheme.textMuted)
            .lineLimit(expanded ? nil : 1)
        }
      }
      Spacer(minLength: 0)
      if showChevron {
        Image(systemName: expanded ? "chevron.up" : "chevron.down")
          .font(.caption.weight(.semibold))
          .foregroundColor(MagicFaceTheme.purple)
      }
    }
    .contentShape(Rectangle())
  }
}

// MARK: - 八字分区卡片

private struct MagicFaceBaziSectionCard<Content: View>: View {
  let title: String
  var subtitle: String? = nil
  var accent: Color = MagicFaceTheme.purple
  /// 为 nil 时始终展开（如关系分析卡片）；有值时可点击收起。
  var isExpanded: Binding<Bool>? = nil
  @ViewBuilder var content: () -> Content

  private var expanded: Bool { isExpanded?.wrappedValue ?? true }
  private var collapsible: Bool { isExpanded != nil }

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      Group {
        if collapsible, let isExpanded {
          Button {
            withAnimation(.easeInOut(duration: 0.22)) {
              isExpanded.wrappedValue.toggle()
            }
          } label: {
            sectionHeader(showChevron: true)
          }
          .buttonStyle(.plain)
        } else {
          sectionHeader(showChevron: false)
        }
      }

      if expanded {
        content()
          .padding(.top, 14)
          .transition(.opacity.combined(with: .move(edge: .top)))
      }
    }
    .padding(16)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(accent.opacity(0.07))
    .overlay(
      RoundedRectangle(cornerRadius: 16, style: .continuous)
        .stroke(accent.opacity(0.18), lineWidth: 1)
    )
    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
  }

  private func sectionHeader(showChevron: Bool) -> some View {
    HStack(spacing: 10) {
      RoundedRectangle(cornerRadius: 2, style: .continuous)
        .fill(accent)
        .frame(width: 4, height: 20)
      VStack(alignment: .leading, spacing: 3) {
        Text(title)
          .font(.subheadline.weight(.semibold))
          .foregroundColor(MagicFaceTheme.textPrimary)
        if let subtitle, !subtitle.isEmpty {
          Text(subtitle)
            .font(.caption)
            .foregroundColor(MagicFaceTheme.textMuted)
            .lineLimit(expanded ? nil : 1)
            .fixedSize(horizontal: false, vertical: true)
        }
      }
      Spacer(minLength: 0)
      if showChevron {
        Image(systemName: expanded ? "chevron.up" : "chevron.down")
          .font(.caption.weight(.semibold))
          .foregroundColor(accent)
      }
    }
    .padding(.vertical, collapsible ? 4 : 0)
    .contentShape(Rectangle())
  }
}

private struct MagicFaceBaziTagChip: View {
  let text: String
  var tint: Color = MagicFaceTheme.purple

  var body: some View {
    Text(text)
      .font(.caption)
      .foregroundColor(tint)
      .padding(.horizontal, 10)
      .padding(.vertical, 6)
      .background(tint.opacity(0.12))
      .clipShape(Capsule())
  }
}

struct MagicFaceBaziLoadingView: View {
  var body: some View {
    HStack(spacing: 10) {
      ProgressView()
      Text("排盘中…")
        .font(.subheadline)
        .foregroundColor(MagicFaceTheme.textSecondary)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(.vertical, 8)
  }
}

// MARK: - 八字详情

enum MagicFaceBaziSection: String, Hashable {
  case pillars, reading, wuxing, shiShen, shenSha, xiYong, yun
}

struct MagicFaceBaziCardView: View {
  let bazi: MagicFaceAPIClient.BaziResponse
  /// 为 nil 时展示全部有数据的区块；指定时只展示对应卡片。
  var includedSections: Set<MagicFaceBaziSection>? = nil
  /// 仅在 `includedSections == nil` 时生效，用于档案页八字内嵌时排除五行等重复区块。
  var excludedSections: Set<MagicFaceBaziSection> = []
  /// 如 `self-bazi`，用于内层小卡片滚动定位。
  var innerScrollIDPrefix: String? = nil
  var onInnerSectionExpanded: ((String) -> Void)? = nil

  @State private var expandedInnerSection: MagicFaceBaziSection? = .pillars

  private let pillarOrder: [(label: String, key: String)] = [
    ("年柱", "year"), ("月柱", "month"), ("日柱", "day"), ("时柱", "hour"),
  ]

  private let wuxingOrder = ["木", "火", "土", "金", "水"]

  /// 展示完整分区卡片（可收起），单区块嵌入时为 false。
  private var wrapsInSectionCard: Bool { includedSections == nil }

  private func innerScrollID(for section: MagicFaceBaziSection) -> String? {
    innerScrollIDPrefix.map { "\($0)-\(section.rawValue)" }
  }

  private func innerSectionBinding(for section: MagicFaceBaziSection) -> Binding<Bool> {
    Binding(
      get: { expandedInnerSection == section },
      set: { shouldExpand in
        withAnimation(.easeInOut(duration: 0.22)) {
          if shouldExpand {
            expandedInnerSection = section
            if let id = innerScrollID(for: section) {
              onInnerSectionExpanded?(id)
            }
          } else {
            expandedInnerSection = nil
          }
        }
      }
    )
  }

  var body: some View {
    VStack(spacing: 12) {
      if shows(.pillars) { pillarsSection }
      if shows(.reading) { readingSection }
      if shows(.wuxing), let wx = bazi.wuxingAnalysis { wuxingSection(wx) }
      if shows(.shiShen), let ss = bazi.shiShen { shiShenSection(ss) }
      if shows(.shenSha), let sha = bazi.shenSha { shenShaSection(sha) }
      if shows(.xiYong), let xy = bazi.xiYongShen { xiYongSection(xy) }
      if shows(.yun), bazi.yunStart != nil || (bazi.daYun?.isEmpty == false) { yunSection }
    }
  }

  private func shows(_ section: MagicFaceBaziSection) -> Bool {
    if let includedSections { return includedSections.contains(section) }
    if excludedSections.contains(section) { return false }
    switch section {
    case .pillars, .reading: return true
    case .wuxing: return bazi.wuxingAnalysis != nil
    case .shiShen: return bazi.shiShen != nil
    case .shenSha: return bazi.shenSha != nil
    case .xiYong: return bazi.xiYongShen != nil
    case .yun: return bazi.yunStart != nil || (bazi.daYun?.isEmpty == false)
    }
  }

  private var pillarsSection: some View {
    baziSectionCard(
      .pillars,
      title: "四柱命盘",
      subtitle: "农历 \(bazi.lunarDate)",
      accent: MagicFaceTheme.purple
    ) {
      VStack(alignment: .leading, spacing: 14) {
        if wrapsInSectionCard {
          Text(bazi.display)
            .font(.title3.weight(.semibold))
            .foregroundColor(MagicFaceTheme.textPrimary)
        }

        HStack(spacing: 8) {
          ForEach(pillarOrder, id: \.key) { item in
            if let pillar = bazi.pillars[item.key] {
              VStack(spacing: 6) {
                Text(item.label)
                  .font(.caption2)
                  .foregroundColor(MagicFaceTheme.textMuted)
                Text(pillar.ganZhi)
                  .font(.system(size: 18, weight: .bold, design: .serif))
                  .foregroundColor(MagicFaceTheme.purpleDeep)
                if let naYin = pillar.naYin, !naYin.isEmpty {
                  Text(naYin)
                    .font(.caption2)
                    .foregroundColor(MagicFaceTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                }
              }
              .frame(maxWidth: .infinity)
              .padding(.vertical, 12)
              .padding(.horizontal, 4)
              .background(MagicFaceTheme.surface)
              .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
          }
        }

        MagicFaceBaziTagChip(text: "日主 \(bazi.dayMaster)\(bazi.dayMasterWuxing)", tint: MagicFaceTheme.purpleDeep)
      }
    }
  }

  private var readingSection: some View {
    baziSectionCard(
      .reading,
      title: "命局解读",
      subtitle: "日主 \(bazi.dayMaster)\(bazi.dayMasterWuxing)",
      accent: MagicFaceTheme.purpleDeep
    ) {
      VStack(alignment: .leading, spacing: 10) {
        Text(bazi.summary)
          .font(.subheadline)
          .foregroundColor(MagicFaceTheme.textSecondary)
          .fixedSize(horizontal: false, vertical: true)
        if let deep = bazi.deepSummary, !deep.isEmpty {
          Text(deep)
            .font(.footnote)
            .foregroundColor(MagicFaceTheme.purple)
            .fixedSize(horizontal: false, vertical: true)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(MagicFaceTheme.lavenderBg)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
      }
    }
  }

  @ViewBuilder
  private func baziSectionCard<Content: View>(
    _ section: MagicFaceBaziSection,
    title: String,
    subtitle: String? = nil,
    accent: Color = MagicFaceTheme.purple,
    @ViewBuilder content: @escaping () -> Content
  ) -> some View {
    if wrapsInSectionCard {
      MagicFaceBaziSectionCard(
        title: title,
        subtitle: subtitle,
        accent: accent,
        isExpanded: innerSectionBinding(for: section),
        content: content
      )
      .id(innerScrollID(for: section))
    } else {
      content()
    }
  }

  private func wuxingSection(_ wx: MagicFaceAPIClient.WuxingAnalysisDTO) -> some View {
    baziSectionCard(.wuxing, title: "五行平衡", subtitle: wx.balance, accent: Color.orange) {
      VStack(alignment: .leading, spacing: 14) {
        HStack {
          MagicFaceBaziTagChip(text: wx.balanceLevel, tint: Color.orange)
          Spacer()
          Text(wx.countsText)
            .font(.caption)
            .foregroundColor(MagicFaceTheme.textMuted)
        }

        HStack(alignment: .bottom, spacing: 10) {
          ForEach(wuxingOrder, id: \.self) { el in
            let score = wx.scores[el] ?? 0
            VStack(spacing: 6) {
              Text(el)
                .font(.caption.weight(.medium))
                .foregroundColor(wuxingColor(el))
              ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                  .fill(MagicFaceTheme.surface)
                  .frame(height: 56)
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                  .fill(wuxingColor(el).opacity(0.75))
                  .frame(height: max(6, CGFloat(score / max(wx.scores.values.max() ?? 1, 0.1)) * 48))
              }
              .frame(maxWidth: .infinity)
              Text(scoreText(score))
                .font(.caption2)
                .foregroundColor(MagicFaceTheme.textMuted)
            }
          }
        }

        if !wx.missing.isEmpty {
          infoRow(label: "缺失", value: wx.missing.joined(separator: "、"), valueColor: MagicFaceTheme.error.opacity(0.9))
        }
        if !wx.shengRelations.isEmpty {
          infoRow(label: "相生", value: wx.shengRelations.joined(separator: "  "), valueColor: Color(red: 0.2, green: 0.55, blue: 0.4))
        }
        if !wx.keRelations.isEmpty {
          infoRow(label: "相克", value: wx.keRelations.joined(separator: "  "), valueColor: Color.orange)
        }
        Text(wx.summary)
          .font(.footnote)
          .foregroundColor(MagicFaceTheme.textSecondary)
          .fixedSize(horizontal: false, vertical: true)
      }
    }
  }

  private func shiShenSection(_ ss: MagicFaceAPIClient.ShiShenDTO) -> some View {
    baziSectionCard(.shiShen, title: "十神", subtitle: ss.summary, accent: Color(red: 0.45, green: 0.52, blue: 0.85)) {
      VStack(spacing: 10) {
        ForEach(["year", "month", "day", "hour"], id: \.self) { key in
          if let p = ss.byPillar[key] {
            HStack(alignment: .top, spacing: 12) {
              Text(p.label)
                .font(.caption.weight(.semibold))
                .foregroundColor(MagicFaceTheme.textMuted)
                .frame(width: 40, alignment: .leading)
              VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                  Text("干")
                    .font(.caption2)
                    .foregroundColor(MagicFaceTheme.textMuted)
                  MagicFaceBaziTagChip(text: p.gan, tint: MagicFaceTheme.purple)
                }
                if !p.zhi.isEmpty {
                  FlowLayout(spacing: 6) {
                    ForEach(p.zhi, id: \.self) { z in
                      MagicFaceBaziTagChip(text: z, tint: MagicFaceTheme.purpleSoft)
                    }
                  }
                }
              }
              Spacer(minLength: 0)
            }
            .padding(12)
            .background(MagicFaceTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
          }
        }

        let topCounts = ss.counts.filter { $0.value > 0 }.sorted { $0.value > $1.value }
        if !topCounts.isEmpty {
          VStack(alignment: .leading, spacing: 8) {
            Text("出现统计")
              .font(.caption)
              .foregroundColor(MagicFaceTheme.textMuted)
            FlowLayout(spacing: 8) {
              ForEach(topCounts, id: \.key) { item in
                MagicFaceBaziTagChip(text: "\(item.key) ×\(item.value)", tint: MagicFaceTheme.purpleDeep)
              }
            }
          }
        }
        if !ss.missing.isEmpty {
          infoRow(label: "未显", value: ss.missing.joined(separator: "、"))
        }
      }
    }
  }

  private func shenShaSection(_ sha: MagicFaceAPIClient.ShenShaDTO) -> some View {
    baziSectionCard(.shenSha, title: "神煞", subtitle: sha.summary, accent: MagicFaceTheme.pink) {
      VStack(spacing: 10) {
        if sha.items.isEmpty {
          Text("未检出常见神煞")
            .font(.footnote)
            .foregroundColor(MagicFaceTheme.textMuted)
        } else {
          ForEach(sha.items) { item in
            HStack(alignment: .top, spacing: 12) {
              VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                  Text(item.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(shenShaColor(item.type))
                  Text(item.type)
                    .font(.caption2.weight(.medium))
                    .foregroundColor(shenShaColor(item.type))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(shenShaColor(item.type).opacity(0.12))
                    .clipShape(Capsule())
                }
                Text(item.pillars.joined(separator: " · "))
                  .font(.caption)
                  .foregroundColor(MagicFaceTheme.textSecondary)
                if !item.note.isEmpty {
                  Text(item.note)
                    .font(.caption)
                    .foregroundColor(MagicFaceTheme.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
                }
              }
              Spacer(minLength: 0)
            }
            .padding(14)
            .background(MagicFaceTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
          }
        }
      }
    }
  }

  private func xiYongSection(_ xy: MagicFaceAPIClient.XiYongShenDTO) -> some View {
    baziSectionCard(.xiYong, title: "喜用神", subtitle: xy.strength, accent: Color(red: 0.72, green: 0.58, blue: 0.28)) {
      VStack(alignment: .leading, spacing: 12) {
        HStack(spacing: 8) {
          MagicFaceBaziTagChip(text: "喜 \(xy.favorable.joined(separator: "、"))", tint: Color(red: 0.2, green: 0.55, blue: 0.4))
          MagicFaceBaziTagChip(
            text: "忌 \(xy.unfavorable.isEmpty ? "无" : xy.unfavorable.joined(separator: "、"))",
            tint: MagicFaceTheme.error.opacity(0.85)
          )
        }
        Text(xy.reason)
          .font(.footnote)
          .foregroundColor(MagicFaceTheme.textSecondary)
          .fixedSize(horizontal: false, vertical: true)
      }
    }
  }

  private var yunSection: some View {
    baziSectionCard(
      .yun,
      title: "大运流年",
      subtitle: bazi.currentLiuNian.map { "流年 \($0.year) \($0.ganZhi)" } ?? bazi.currentDaYun?.ganZhi,
      accent: MagicFaceTheme.purpleSoft
    ) {
      VStack(alignment: .leading, spacing: 12) {
        if let start = bazi.yunStart?.description {
          Text(start)
            .font(.footnote)
            .foregroundColor(MagicFaceTheme.textSecondary)
        }
        if let daYun = bazi.daYun, !daYun.isEmpty {
          VStack(spacing: 8) {
            ForEach(daYun.indices, id: \.self) { i in
              let dy = daYun[i]
              HStack(spacing: 12) {
                Text(dy.ganZhi)
                  .font(.subheadline.weight(dy.isCurrent == true ? .bold : .medium))
                  .foregroundColor(dy.isCurrent == true ? MagicFaceTheme.purple : MagicFaceTheme.textPrimary)
                  .frame(width: 36, alignment: .leading)
                Text("\(dy.startAge)–\(dy.endAge) 岁")
                  .font(.caption)
                  .foregroundColor(MagicFaceTheme.textSecondary)
                Spacer()
                Text("\(dy.startYear)–\(dy.endYear)")
                  .font(.caption)
                  .foregroundColor(MagicFaceTheme.textMuted)
              }
              .padding(.horizontal, 12)
              .padding(.vertical, 10)
              .background(dy.isCurrent == true ? MagicFaceTheme.purple.opacity(0.1) : MagicFaceTheme.surface)
              .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
          }
        }
        if let liuNian = bazi.liuNian, !liuNian.isEmpty {
          Text("流年")
            .font(.caption.weight(.semibold))
            .foregroundColor(MagicFaceTheme.textMuted)
            .padding(.top, 4)
          FlowLayout(spacing: 8) {
            ForEach(liuNian.indices, id: \.self) { i in
              let ln = liuNian[i]
              MagicFaceBaziTagChip(
                text: ln.isCurrent == true ? "★ \(ln.year) \(ln.ganZhi)" : "\(ln.year) \(ln.ganZhi)",
                tint: ln.isCurrent == true ? MagicFaceTheme.purple : MagicFaceTheme.textMuted
              )
            }
          }
        }
      }
    }
  }

  private func infoRow(label: String, value: String, valueColor: Color = MagicFaceTheme.textSecondary) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      Text(label)
        .font(.caption2.weight(.semibold))
        .foregroundColor(MagicFaceTheme.textMuted)
      Text(value)
        .font(.footnote)
        .foregroundColor(valueColor)
        .fixedSize(horizontal: false, vertical: true)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private func scoreText(_ score: Double) -> String {
    score == score.rounded() ? String(Int(score)) : String(format: "%.1f", score)
  }

  private func wuxingColor(_ element: String) -> Color {
    switch element {
    case "木": return Color(red: 0.28, green: 0.62, blue: 0.38)
    case "火": return Color(red: 0.88, green: 0.38, blue: 0.32)
    case "土": return Color(red: 0.82, green: 0.62, blue: 0.28)
    case "金": return Color(red: 0.55, green: 0.58, blue: 0.65)
    case "水": return MagicFaceTheme.purple
    default: return MagicFaceTheme.purple
    }
  }

  private func shenShaColor(_ type: String) -> Color {
    switch type {
    case "吉": return Color(red: 0.2, green: 0.55, blue: 0.35)
    case "凶": return MagicFaceTheme.error
    default: return MagicFaceTheme.purple
    }
  }
}

// MARK: - 简易流式布局

private struct FlowLayout: Layout {
  var spacing: CGFloat = 8

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let width = proposal.width ?? 0
    var x: CGFloat = 0
    var y: CGFloat = 0
    var rowHeight: CGFloat = 0
    for subview in subviews {
      let size = subview.sizeThatFits(.unspecified)
      if x + size.width > width, x > 0 {
        x = 0
        y += rowHeight + spacing
        rowHeight = 0
      }
      rowHeight = max(rowHeight, size.height)
      x += size.width + spacing
    }
    return CGSize(width: width, height: y + rowHeight)
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    var x = bounds.minX
    var y = bounds.minY
    var rowHeight: CGFloat = 0
    for subview in subviews {
      let size = subview.sizeThatFits(.unspecified)
      if x + size.width > bounds.maxX, x > bounds.minX {
        x = bounds.minX
        y += rowHeight + spacing
        rowHeight = 0
      }
      subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
      rowHeight = max(rowHeight, size.height)
      x += size.width + spacing
    }
  }
}

// MARK: - 可收起维度板块

private struct MagicFaceAstroCollapsibleSection<Content: View>: View {
  let title: String
  var subtitle: String? = nil
  var accent: Color = MagicFaceTheme.purple
  @Binding var isExpanded: Bool
  @ViewBuilder var content: () -> Content

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      Button {
        isExpanded.toggle()
      } label: {
        HStack(spacing: 10) {
          RoundedRectangle(cornerRadius: 2, style: .continuous)
            .fill(accent)
            .frame(width: 4, height: 22)
          VStack(alignment: .leading, spacing: 3) {
            Text(title)
              .font(.subheadline.weight(.semibold))
              .foregroundColor(MagicFaceTheme.textPrimary)
            if let subtitle, !subtitle.isEmpty {
              Text(subtitle)
                .font(.caption)
                .foregroundColor(MagicFaceTheme.textMuted)
                .lineLimit(isExpanded ? nil : 1)
            }
          }
          Spacer(minLength: 0)
          Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
            .font(.caption.weight(.semibold))
            .foregroundColor(accent)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)

      if isExpanded {
        content()
          .padding(.top, 14)
          .transition(.opacity.combined(with: .move(edge: .top)))
      }
    }
    .padding(16)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(accent.opacity(0.06))
    .overlay(
      RoundedRectangle(cornerRadius: 16, style: .continuous)
        .stroke(accent.opacity(0.16), lineWidth: 1)
    )
    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
  }
}

private struct MagicFaceAstroInsightBody: View {
  let insight: MagicFacePersonalProfileAnalysis.AstroDimensionInsight

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text(insight.summary)
        .font(.subheadline)
        .foregroundColor(MagicFaceTheme.textPrimary)
        .fixedSize(horizontal: false, vertical: true)
      Text(insight.blendNote)
        .font(.footnote)
        .foregroundColor(MagicFaceTheme.purple)
        .fixedSize(horizontal: false, vertical: true)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MagicFaceTheme.lavenderBg)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
  }
}

// MARK: - 命理档案（可收起维度）

private enum AstroProfileSection: String, Hashable {
  case zodiac, constellation, mbti, blood, bazi, wuxing, ai
}

private struct MagicFaceAstroProfileSections: View {
  let input: MagicFacePersonalProfileAnalysis.AstroProfileInput
  let bazi: MagicFaceAPIClient.BaziResponse?
  let baziLoading: Bool
  let baziError: String?
  var scrollIDPrefix: String = "profile"
  var onRetryBazi: (() -> Void)? = nil
  var onSectionExpanded: ((String) -> Void)? = nil

  @State private var expandedSection: AstroProfileSection?
  @State private var expandedAISubSection: String?

  private var visibleSections: [AstroProfileSection] {
    var sections: [AstroProfileSection] = []
    if input.showsZodiacSection(bazi: bazi) { sections.append(.zodiac) }
    if input.showsConstellationSection(bazi: bazi) { sections.append(.constellation) }
    if input.showsMBTISection() { sections.append(.mbti) }
    if input.showsBloodSection() { sections.append(.blood) }
    if input.showsBaziSection(bazi: bazi, baziLoading: baziLoading, baziError: baziError) { sections.append(.bazi) }
    if input.showsWuxingSection(bazi: bazi, baziLoading: baziLoading) { sections.append(.wuxing) }
    if input.showsAISummarySection(bazi: bazi, baziLoading: baziLoading) { sections.append(.ai) }
    return sections
  }

  private var zodiacInsight: MagicFacePersonalProfileAnalysis.AstroDimensionInsight {
    MagicFacePersonalProfileAnalysis.zodiacInsight(input: input, bazi: bazi)
  }
  private var constellationInsight: MagicFacePersonalProfileAnalysis.AstroDimensionInsight {
    MagicFacePersonalProfileAnalysis.constellationInsight(input: input, bazi: bazi)
  }
  private var mbtiInsight: MagicFacePersonalProfileAnalysis.AstroDimensionInsight {
    MagicFacePersonalProfileAnalysis.mbtiInsight(input: input, bazi: bazi)
  }
  private var bloodInsight: MagicFacePersonalProfileAnalysis.AstroDimensionInsight {
    MagicFacePersonalProfileAnalysis.bloodTypeInsight(input: input, bazi: bazi)
  }
  private var baziInsight: MagicFacePersonalProfileAnalysis.AstroDimensionInsight {
    MagicFacePersonalProfileAnalysis.baziInsight(input: input, bazi: bazi)
  }
  private var wuxingInsight: MagicFacePersonalProfileAnalysis.AstroDimensionInsight {
    MagicFacePersonalProfileAnalysis.wuxingInsight(input: input, bazi: bazi)
  }
  private var baziSubtitle: String {
    if baziLoading { return "排盘中…" }
    if baziError != nil { return "排盘失败，点此重试" }
    return baziInsight.headline
  }

  private var wuxingSubtitle: String {
    if baziLoading { return "待排盘" }
    if baziError != nil { return "需先完成八字排盘" }
    return wuxingInsight.headline
  }

  private var aiSummarySections: [MagicFacePersonalProfileAnalysis.HolisticAISummarySection] {
    MagicFacePersonalProfileAnalysis.holisticAISummarySections(input: input, bazi: bazi)
  }

  private func scrollID(for section: AstroProfileSection) -> String {
    "\(scrollIDPrefix)-\(section.rawValue)"
  }

  private func expandedBinding(for section: AstroProfileSection) -> Binding<Bool> {
    Binding(
      get: { expandedSection == section },
      set: { shouldExpand in
        withAnimation(.easeInOut(duration: 0.22)) {
          if shouldExpand {
            expandedSection = section
            onSectionExpanded?(scrollID(for: section))
          } else {
            expandedSection = nil
          }
        }
      }
    )
  }

  @ViewBuilder
  private func profileSectionCard<Content: View>(
    _ section: AstroProfileSection,
    title: String,
    subtitle: String? = nil,
    accent: Color = MagicFaceTheme.purple,
    @ViewBuilder content: @escaping () -> Content
  ) -> some View {
    MagicFaceAstroCollapsibleSection(
      title: title,
      subtitle: subtitle,
      accent: accent,
      isExpanded: expandedBinding(for: section),
      content: content
    )
    .id(scrollID(for: section))
  }

  var body: some View {
    VStack(spacing: 12) {
      if input.showsZodiacSection(bazi: bazi) {
        profileSectionCard(
          .zodiac,
          title: "生肖",
          subtitle: zodiacInsight.headline,
          accent: Color(red: 0.82, green: 0.58, blue: 0.22)
        ) {
          MagicFaceAstroInsightBody(insight: zodiacInsight)
        }
      }

      if input.showsConstellationSection(bazi: bazi) {
        profileSectionCard(
          .constellation,
          title: "星座",
          subtitle: constellationInsight.headline,
          accent: MagicFaceTheme.purple
        ) {
          MagicFaceAstroInsightBody(insight: constellationInsight)
        }
      }

      if input.showsMBTISection() {
        profileSectionCard(
          .mbti,
          title: "MBTI",
          subtitle: mbtiInsight.headline,
          accent: Color(red: 0.38, green: 0.52, blue: 0.82)
        ) {
          MagicFaceAstroInsightBody(insight: mbtiInsight)
        }
      }

      if input.showsBloodSection() {
        profileSectionCard(
          .blood,
          title: "血型",
          subtitle: bloodInsight.headline,
          accent: MagicFaceTheme.pink
        ) {
          if let blood = input.bloodType {
            VStack(alignment: .leading, spacing: 12) {
              MagicFaceAstroInsightBody(insight: bloodInsight)
              FlowLayout(spacing: 8) {
                ForEach(blood.traits, id: \.self) { trait in
                  MagicFaceBaziTagChip(text: trait, tint: MagicFaceTheme.pink)
                }
              }
            }
          } else {
            MagicFaceAstroInsightBody(insight: bloodInsight)
          }
        }
      }

      if input.showsBaziSection(bazi: bazi, baziLoading: baziLoading, baziError: baziError) {
        baziSection
      }

      if input.showsWuxingSection(bazi: bazi, baziLoading: baziLoading) {
        profileSectionCard(
          .wuxing,
          title: "五行",
          subtitle: wuxingSubtitle,
          accent: Color.orange
        ) {
          if let bazi, bazi.wuxingAnalysis != nil {
            MagicFaceBaziCardView(bazi: bazi, includedSections: [.wuxing])
          } else if baziLoading {
            MagicFaceBaziLoadingView()
          } else {
            MagicFaceAstroInsightBody(insight: wuxingInsight)
          }
        }
      }

      if input.showsAISummarySection(bazi: bazi, baziLoading: baziLoading) {
        aiSummaryCollapsibleSections
      }
    }
    .onAppear {
      if expandedSection == nil {
        expandedSection = visibleSections.first
      }
    }
    .onChange(of: visibleSections.map(\.rawValue).joined(separator: "|")) { _ in
      if let expandedSection, !visibleSections.contains(expandedSection) {
        self.expandedSection = visibleSections.first
      } else if expandedSection == nil {
        expandedSection = visibleSections.first
      }
    }
  }

  private func aiSubScrollID(for title: String) -> String {
    "\(scrollIDPrefix)-ai-\(title)"
  }

  private func aiSubExpandedBinding(for title: String) -> Binding<Bool> {
    Binding(
      get: { expandedAISubSection == title },
      set: { shouldExpand in
        withAnimation(.easeInOut(duration: 0.2)) {
          if shouldExpand {
            expandedAISubSection = title
            expandedSection = .ai
            onSectionExpanded?(aiSubScrollID(for: title))
          } else {
            expandedAISubSection = nil
          }
        }
      }
    )
  }

  @ViewBuilder
  private var aiSummaryCollapsibleSections: some View {
    profileSectionCard(
      .ai,
      title: "AI 整体总结",
      subtitle: baziLoading ? "正在整合各维度信息…" : "个人 · 运势 · 事业 · 婚姻 · 家庭",
      accent: MagicFaceTheme.pink
    ) {
      if baziLoading {
        HStack(spacing: 10) {
          ProgressView()
          Text("生成个人、运势、事业、婚姻与家庭要点…")
            .font(.footnote)
            .foregroundColor(MagicFaceTheme.textSecondary)
        }
      } else {
        VStack(spacing: 10) {
          ForEach(aiSummarySections) { section in
            MagicFaceAstroCollapsibleSection(
              title: section.title,
              subtitle: aiSummaryPreview(section.body),
              accent: aiSummaryAccent(for: section.title),
              isExpanded: aiSubExpandedBinding(for: section.title)
            ) {
              Text(section.body)
                .font(.footnote)
                .foregroundColor(MagicFaceTheme.textSecondary)
                .lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)
            }
            .id(aiSubScrollID(for: section.title))
          }

          Text(MagicFacePersonalProfileAnalysis.holisticAISummaryDisclaimer())
            .font(.caption2)
            .foregroundColor(MagicFaceTheme.textMuted)
            .lineSpacing(4)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 4)
        }
      }
    }
  }

  private func aiSummaryAccent(for title: String) -> Color {
    switch title {
    case "个人": return MagicFaceTheme.pink
    case "运势": return MagicFaceTheme.purple
    case "事业": return Color(red: 0.38, green: 0.52, blue: 0.82)
    case "婚姻": return Color(red: 0.88, green: 0.42, blue: 0.52)
    case "家庭": return Color(red: 0.82, green: 0.58, blue: 0.22)
    default: return MagicFaceTheme.pink
    }
  }

  private func aiSummaryPreview(_ text: String, limit: Int = 34) -> String {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard trimmed.count > limit else { return trimmed }
    return String(trimmed.prefix(limit)) + "…"
  }

  private var baziSection: some View {
    profileSectionCard(
      .bazi,
      title: "八字",
      subtitle: baziSubtitle,
      accent: MagicFaceTheme.purpleDeep
    ) {
      if baziLoading {
        MagicFaceBaziLoadingView()
      } else if let baziError {
        VStack(alignment: .leading, spacing: 12) {
          Text(baziError)
            .font(.footnote)
            .foregroundColor(MagicFaceTheme.error)
            .fixedSize(horizontal: false, vertical: true)
          if let onRetryBazi {
            Button("重新排盘", action: onRetryBazi)
              .font(.subheadline.weight(.semibold))
              .foregroundColor(MagicFaceTheme.purple)
          }
        }
      } else if let bazi {
        MagicFaceBaziCardView(
          bazi: bazi,
          excludedSections: [.wuxing],
          innerScrollIDPrefix: "\(scrollIDPrefix)-bazi",
          onInnerSectionExpanded: { id in
            withAnimation(.easeInOut(duration: 0.22)) {
              expandedSection = .bazi
            }
            onSectionExpanded?(id)
          }
        )
      } else {
        MagicFaceAstroInsightBody(insight: baziInsight)
      }
    }
  }
}

// MARK: - 档案概览

struct MagicFaceBirthProfileOverview: View {
  let bloodType: MagicFaceBloodType?
  let birthDate: Date
  let bazi: MagicFaceAPIClient.BaziResponse?
  let baziLoading: Bool
  var compact: Bool = false

  private var constellation: MagicFaceAstroEngine.Constellation {
    MagicFaceAstroEngine.constellation(for: birthDate)
  }

  private var zodiacAnimal: String {
    guard let animal = MagicFacePersonalProfileAnalysis.zodiacAnimal(from: bazi) else { return "—" }
    return "属\(animal)"
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
        profileChip(label: "血型", value: bloodType?.displayName ?? "未填写")
        profileChip(label: "属相", value: zodiacAnimal)
        profileChip(label: "星座", value: constellation.displayName)
      }

      if !compact {
        profileRow(label: "八字") {
          if baziLoading {
            Text("排盘中…").foregroundColor(MagicFaceTheme.textSecondary)
          } else if let bazi {
            Text(bazi.display)
              .font(.subheadline.weight(.semibold))
              .foregroundColor(MagicFaceTheme.textPrimary)
          } else {
            Text("—").foregroundColor(MagicFaceTheme.textMuted)
          }
        }
        profileRow(label: "五行") {
          if baziLoading {
            Text("排盘中…").foregroundColor(MagicFaceTheme.textSecondary)
          } else if let bazi {
            VStack(alignment: .leading, spacing: 6) {
              Text(MagicFacePersonalProfileAnalysis.wuxingSummary(from: bazi))
                .font(.subheadline.weight(.medium))
              if let xy = bazi.xiYongShen {
                Text("喜 \(xy.favorable.joined(separator: "、")) · 忌 \(xy.unfavorable.isEmpty ? "无" : xy.unfavorable.joined(separator: "、"))")
                  .font(.caption)
                  .foregroundColor(MagicFaceTheme.textMuted)
              }
            }
          } else {
            Text("—").foregroundColor(MagicFaceTheme.textMuted)
          }
        }
      }
    }
  }

  private func profileChip(label: String, value: String) -> some View {
    VStack(spacing: 6) {
      Text(value)
        .font(.subheadline.bold())
        .foregroundColor(MagicFaceTheme.purpleDeep)
        .lineLimit(2)
        .minimumScaleFactor(0.8)
        .multilineTextAlignment(.center)
      Text(label)
        .font(.caption2)
        .foregroundColor(MagicFaceTheme.textMuted)
    }
    .frame(maxWidth: .infinity, minHeight: 64)
    .padding(.horizontal, 6)
    .padding(.vertical, 10)
    .background(MagicFaceTheme.lavenderBg)
    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
  }

  private func profileRow<Content: View>(label: String, @ViewBuilder content: () -> Content) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(label)
        .font(.caption.weight(.semibold))
        .foregroundColor(MagicFaceTheme.textMuted)
      content()
    }
    .padding(14)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(MagicFaceTheme.lavenderBg.opacity(0.55))
    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
  }
}

// MARK: - 分析 Tab

private enum PartnerFormSheet: Identifiable {
  case birthDate, birthTime, zodiac, constellation, mbti
  var id: Self { self }
}

struct MagicFaceAstroTabView: View {
  let apiBaseURL: String
  @State private var profile: MagicFaceUserProfile
  @State private var partnerInput = MagicFacePersonalProfileAnalysis.AstroProfileInput.empty
  @State private var partnerSheet: PartnerFormSheet?
  @State private var partnerDraftBirth = MagicFaceUserProfile.defaultBirthDate
  @State private var partnerDraftTime = MagicFaceUserProfile.defaultBirthTime
  @State private var result: MagicFaceAstroEngine.RelationResult?
  @State private var selfBazi: MagicFaceAPIClient.BaziResponse?
  @State private var selfBaziError: String?
  @State private var selfBaziLoading = false
  @State private var partnerBazi: MagicFaceAPIClient.BaziResponse?
  @State private var partnerBaziError: String?
  @State private var partnerBaziLoading = false
  @State private var partnerBaziTask: Task<Void, Never>?
  @State private var selfProfilePanelExpanded = true
  @State private var partnerProfilePanelExpanded = true

  init(apiBaseURL: String, profile: MagicFaceUserProfile) {
    self.apiBaseURL = apiBaseURL
    _profile = State(initialValue: profile)
  }

  var body: some View {
    NavigationView {
      ScrollViewReader { proxy in
        ScrollView {
          VStack(spacing: 20) {
            MagicFaceAstroPanel(
              title: "你的命理档案",
              subtitle: profileDimensionSubtitle(for: .from(profile: profile), bazi: selfBazi, baziLoading: selfBaziLoading),
              isExpanded: $selfProfilePanelExpanded
            ) {
              MagicFaceAstroProfileSections(
                input: .from(profile: profile),
                bazi: selfBazi,
                baziLoading: selfBaziLoading,
                baziError: selfBaziError,
                scrollIDPrefix: "self",
                onRetryBazi: { Task { await loadSelfBazi() } },
                onSectionExpanded: { id in
                  scrollToProfileSection(id: id, proxy: proxy, expandSelfPanel: true)
                }
              )
            }
            .id("panel-self")

            partnerPanel(scrollProxy: proxy)
          }
          .padding(.horizontal, 16)
          .padding(.vertical, 12)
          .padding(.bottom, 24)
        }
        .magicFacePageBackground()
      }
      .navigationTitle("关系分析")
      .onAppear {
        if let saved = MagicFaceUserProfileStore.load() {
          profile = saved
        }
        resetPartnerForm()
        Task { await loadSelfBazi() }
      }
      .onChange(of: profile.birthDate) { _ in Task { await loadSelfBazi() } }
      .onChange(of: profile.birthTime) { _ in Task { await loadSelfBazi() } }
      .onChange(of: profile.birthTimeKnown) { _ in Task { await loadSelfBazi() } }
      .onChange(of: profile.gender) { _ in Task { await loadSelfBazi() } }
      .onChange(of: partnerInput.bloodType) { _ in refreshPartnerAnalysis() }
      .onChange(of: partnerInput.mbti) { _ in refreshPartnerAnalysis() }
      .onChange(of: partnerInput.birthDate) { _ in refreshPartnerAnalysis() }
      .onChange(of: partnerInput.zodiacAnimal) { _ in refreshPartnerAnalysis() }
      .onChange(of: partnerInput.constellation) { _ in refreshPartnerAnalysis() }
      .onDisappear {
        partnerBaziTask?.cancel()
      }
      .onChange(of: partnerSheet) { sheet in
        guard let sheet else { return }
        if sheet == .birthDate {
          partnerDraftBirth = partnerInput.birthDate ?? MagicFaceUserProfile.defaultBirthDate
        }
        if sheet == .birthTime {
          partnerDraftTime = partnerInput.birthTime
        }
      }
      .sheet(item: $partnerSheet) { sheet in
        partnerSheetContent(for: sheet)
      }
    }
    .navigationViewStyle(.stack)
  }

  private func isNestedInnerCardID(_ id: String) -> Bool {
    id.contains("-bazi-") || id.contains("-ai-")
  }

  private func scrollAnchor(for id: String) -> UnitPoint {
    if isNestedInnerCardID(id) {
      return UnitPoint(x: 0.5, y: 0.16)
    }
    return UnitPoint(x: 0.5, y: 0.1)
  }

  private func scrollToProfileSection(
    id: String,
    proxy: ScrollViewProxy,
    expandSelfPanel: Bool = false,
    expandPartnerPanel: Bool = false
  ) {
    if expandSelfPanel, id.hasPrefix("self-") {
      withAnimation(.easeInOut(duration: 0.22)) {
        selfProfilePanelExpanded = true
      }
    }
    if expandPartnerPanel, id.hasPrefix("partner-") {
      withAnimation(.easeInOut(duration: 0.22)) {
        partnerProfilePanelExpanded = true
      }
    }
    let anchor = scrollAnchor(for: id)
    let nested = isNestedInnerCardID(id)
    let firstDelay: UInt64 = nested ? 300_000_000 : 240_000_000
    let secondDelay: UInt64 = nested ? 340_000_000 : 260_000_000

    Task { @MainActor in
      try? await Task.sleep(nanoseconds: firstDelay)
      withAnimation(.easeInOut(duration: 0.32)) {
        proxy.scrollTo(id, anchor: anchor)
      }
      try? await Task.sleep(nanoseconds: secondDelay)
      withAnimation(.easeInOut(duration: 0.28)) {
        proxy.scrollTo(id, anchor: anchor)
      }
      if nested {
        try? await Task.sleep(nanoseconds: 280_000_000)
        withAnimation(.easeInOut(duration: 0.24)) {
          proxy.scrollTo(id, anchor: anchor)
        }
      }
    }
  }

  private func partnerPanel(scrollProxy: ScrollViewProxy) -> some View {
    MagicFaceAstroPanel(
      title: "对方命理档案",
      subtitle: "填写任意一项即可解读 · 未知项选「无」",
      isExpanded: $partnerProfilePanelExpanded
    ) {
      VStack(spacing: 16) {
        VStack(spacing: 12) {
          partnerFormPickerRow(
            label: "出生日期",
            value: partnerBirthDisplay,
            isPlaceholder: partnerInput.birthDate == nil
          ) { partnerSheet = .birthDate }

          partnerFormPickerRow(
            label: "出生时间",
            value: partnerBirthTimeDisplay,
            isPlaceholder: partnerInput.birthDate != nil && !partnerInput.birthTimeKnown
          ) { partnerSheet = .birthTime }

          partnerFormPickerRow(
            label: "生肖",
            value: partnerZodiacDisplay,
            isPlaceholder: partnerInput.effectiveZodiac(bazi: partnerBazi) == nil
          ) { partnerSheet = .zodiac }

          partnerFormPickerRow(
            label: "星座",
            value: partnerConstellationDisplay,
            isPlaceholder: partnerInput.effectiveConstellation(bazi: partnerBazi) == nil
          ) { partnerSheet = .constellation }

          VStack(alignment: .leading, spacing: 8) {
            partnerFormLabel("血型")
            Picker("血型", selection: $partnerInput.bloodType) {
              Text("无").tag(nil as MagicFaceBloodType?)
              ForEach(MagicFaceBloodType.allCases) { type in
                Text(type.displayName).tag(Optional(type))
              }
            }
            .pickerStyle(.segmented)
          }

          partnerFormPickerRow(
            label: "MBTI",
            value: partnerMbtiDisplay,
            isPlaceholder: partnerInput.mbti == nil
          ) { partnerSheet = .mbti }
        }
        .padding(14)
        .background(MagicFaceTheme.lavenderBg.opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

        if partnerInput.hasAnyField {
          MagicFaceAstroProfileSections(
            input: partnerInput,
            bazi: partnerBazi,
            baziLoading: partnerBaziLoading,
            baziError: partnerBaziError,
            scrollIDPrefix: "partner",
            onSectionExpanded: { id in
              scrollToProfileSection(id: id, proxy: scrollProxy, expandPartnerPanel: true)
            }
          )

          if let result {
            MagicFaceBaziSectionCard(
              title: "关系分析",
              subtitle: "\(result.score) 分 · \(result.tier.label)",
              accent: MagicFaceTheme.pink
            ) {
              VStack(alignment: .leading, spacing: 10) {
                Text(result.summary)
                  .font(.subheadline)
                  .foregroundColor(MagicFaceTheme.textPrimary)
                  .fixedSize(horizontal: false, vertical: true)
                Text(result.advice)
                  .font(.footnote)
                  .foregroundColor(MagicFaceTheme.textSecondary)
                  .fixedSize(horizontal: false, vertical: true)
              }
            }
          }

          Text("出生时间选「未知」时按 12:00 排盘；仅展示已填写维度的解读卡片。")
            .font(.caption2)
            .foregroundColor(MagicFaceTheme.textMuted)
        } else {
          Text("至少填写一项（生日、生肖、星座、血型、MBTI 任选其一），未知项保持「无」即可。")
            .font(.footnote)
            .foregroundColor(MagicFaceTheme.textMuted)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
      }
    }
    .id("panel-partner")
  }

  private var partnerBirthDisplay: String {
    guard let birth = partnerInput.birthDate else { return "无" }
    let f = DateFormatter()
    f.locale = Locale(identifier: "zh-Hans_CN")
    f.dateFormat = "yyyy年M月d日"
    return f.string(from: birth)
  }

  private var partnerBirthTimeDisplay: String {
    guard partnerInput.birthDate != nil else { return "无" }
    guard partnerInput.birthTimeKnown else { return "未知（按 12:00 排盘）" }
    let f = DateFormatter()
    f.dateFormat = "HH:mm"
    return f.string(from: partnerInput.birthTime)
  }

  private var partnerZodiacDisplay: String {
    if let manual = partnerInput.zodiacAnimal { return "属\(manual)" }
    if let auto = partnerInput.effectiveZodiac(bazi: partnerBazi), partnerInput.birthDate != nil {
      return "自动 · 属\(auto)"
    }
    return "无"
  }

  private var partnerConstellationDisplay: String {
    if let manual = partnerInput.constellation { return manual.displayName }
    if let auto = partnerInput.effectiveConstellation(bazi: partnerBazi), partnerInput.birthDate != nil {
      return "自动 · \(auto.displayName)"
    }
    return "无"
  }

  private var partnerMbtiDisplay: String {
    partnerInput.mbti ?? "无"
  }

  @ViewBuilder
  private func partnerSheetContent(for sheet: PartnerFormSheet) -> some View {
    NavigationView {
      Group {
        switch sheet {
        case .birthDate:
          VStack(spacing: 16) {
            DatePicker("出生日期", selection: $partnerDraftBirth, displayedComponents: .date)
              .datePickerStyle(.wheel)
              .labelsHidden()
              .environment(\.locale, Locale(identifier: "zh-Hans_CN"))
              .padding()
            Text("选择「未知」表示不清楚对方生日")
              .font(.caption)
              .foregroundColor(MagicFaceTheme.textMuted)
          }
          .navigationTitle("对方出生日期")
          .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("取消") { partnerSheet = nil } }
            ToolbarItem(placement: .primaryAction) {
              Button("未知") {
                partnerInput.birthDate = nil
                partnerInput.birthTimeKnown = false
                partnerSheet = nil
                refreshPartnerAnalysis()
              }
            }
            ToolbarItem(placement: .confirmationAction) {
              Button("确定") {
                partnerInput.birthDate = partnerDraftBirth
                partnerSheet = nil
                refreshPartnerAnalysis()
              }
              .fontWeight(.semibold)
            }
          }
        case .birthTime:
          VStack(spacing: 16) {
            DatePicker("出生时间", selection: $partnerDraftTime, displayedComponents: .hourAndMinute)
              .datePickerStyle(.wheel)
              .labelsHidden()
              .environment(\.locale, Locale(identifier: "zh-Hans_CN"))
              .padding()
          }
          .navigationTitle("对方出生时间")
          .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("取消") { partnerSheet = nil } }
            ToolbarItem(placement: .primaryAction) {
              Button("未知") {
                partnerInput.birthTimeKnown = false
                partnerSheet = nil
                refreshPartnerAnalysis()
              }
            }
            ToolbarItem(placement: .confirmationAction) {
              Button("确定") {
                partnerInput.birthTime = partnerDraftTime
                partnerInput.birthTimeKnown = true
                partnerSheet = nil
                refreshPartnerAnalysis()
              }
              .fontWeight(.semibold)
            }
          }
        case .zodiac:
          List {
            Button("无") {
              partnerInput.zodiacAnimal = nil
              partnerSheet = nil
              refreshPartnerAnalysis()
            }
            if partnerInput.birthDate != nil {
              Button("自动（按生日推算）") {
                partnerInput.zodiacAnimal = nil
                partnerSheet = nil
                refreshPartnerAnalysis()
              }
            }
            ForEach(MagicFacePersonalProfileAnalysis.chineseZodiacAnimals, id: \.self) { animal in
              Button("属\(animal)") {
                partnerInput.zodiacAnimal = animal
                partnerSheet = nil
                refreshPartnerAnalysis()
              }
            }
          }
          .navigationTitle("对方生肖")
          .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("取消") { partnerSheet = nil } }
          }
        case .constellation:
          List {
            Button("无") {
              partnerInput.constellation = nil
              partnerSheet = nil
              refreshPartnerAnalysis()
            }
            if partnerInput.birthDate != nil {
              Button("自动（按生日推算）") {
                partnerInput.constellation = nil
                partnerSheet = nil
                refreshPartnerAnalysis()
              }
            }
            ForEach(MagicFaceAstroEngine.Constellation.allCases) { sign in
              Button(sign.displayName) {
                partnerInput.constellation = sign
                partnerSheet = nil
                refreshPartnerAnalysis()
              }
            }
          }
          .navigationTitle("对方星座")
          .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("取消") { partnerSheet = nil } }
          }
        case .mbti:
          List {
            Button("无") {
              partnerInput.mbti = nil
              partnerSheet = nil
              refreshPartnerAnalysis()
            }
            ForEach(MagicFaceUserProfile.mbtiOptions, id: \.self) { type in
              Button(type) {
                partnerInput.mbti = type
                partnerSheet = nil
                refreshPartnerAnalysis()
              }
            }
          }
          .navigationTitle("对方 MBTI")
          .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("取消") { partnerSheet = nil } }
          }
        }
      }
      .navigationBarTitleDisplayMode(.inline)
    }
    .navigationViewStyle(.stack)
  }

  private func partnerFormLabel(_ text: String) -> some View {
    Text(text)
      .font(.caption.weight(.semibold))
      .foregroundColor(MagicFaceTheme.textMuted)
  }

  private func partnerFormPickerRow(
    label: String,
    value: String,
    isPlaceholder: Bool,
    action: @escaping () -> Void
  ) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      partnerFormLabel(label)
      Button(action: action) {
        HStack(spacing: 10) {
          Text(value)
            .font(.subheadline)
            .foregroundColor(isPlaceholder ? MagicFaceTheme.textMuted : MagicFaceTheme.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
          Image(systemName: "chevron.right")
            .font(.caption.weight(.semibold))
            .foregroundColor(MagicFaceTheme.purple)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .background(MagicFaceTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
      }
      .buttonStyle(.plain)
    }
  }

  private func resetPartnerForm() {
    partnerBaziTask?.cancel()
    partnerInput = .empty
    partnerDraftBirth = MagicFaceUserProfile.defaultBirthDate
    partnerDraftTime = MagicFaceUserProfile.defaultBirthTime
    partnerBazi = nil
    partnerBaziError = nil
    partnerBaziLoading = false
    partnerSheet = nil
    result = nil
  }

  private func refreshPartnerAnalysis() {
    if partnerInput.birthDate != nil {
      schedulePartnerBaziLoad()
    } else {
      partnerBaziTask?.cancel()
      partnerBazi = nil
      partnerBaziError = nil
      partnerBaziLoading = false
    }
    updateRelationResult()
  }

  private func profileDimensionSubtitle(
    for input: MagicFacePersonalProfileAnalysis.AstroProfileInput,
    bazi: MagicFaceAPIClient.BaziResponse?,
    baziLoading: Bool
  ) -> String {
    var labels: [String] = []
    if input.showsZodiacSection(bazi: bazi) { labels.append("生肖") }
    if input.showsConstellationSection(bazi: bazi) { labels.append("星座") }
    if input.showsMBTISection() { labels.append("MBTI") }
    if input.showsBloodSection() { labels.append("血型") }
    if input.showsBaziSection(bazi: bazi, baziLoading: baziLoading, baziError: nil) { labels.append("八字") }
    if input.showsWuxingSection(bazi: bazi, baziLoading: baziLoading) { labels.append("五行") }
    return labels.isEmpty ? "完善资料后展示对应解读" : labels.joined(separator: " · ")
  }

  private func updateRelationResult() {
    guard partnerInput.hasAnyField else {
      result = nil
      return
    }
    result = MagicFaceAstroEngine.relationFromAvailable(
      selfInput: .from(profile: profile),
      selfBazi: selfBazi,
      partnerInput: partnerInput,
      partnerBazi: partnerBazi
    )
  }

  private func schedulePartnerBaziLoad() {
    partnerBaziTask?.cancel()
    partnerBaziTask = Task { await loadPartnerBazi() }
  }

  private func loadSelfBazi() async {
    await MainActor.run {
      selfBaziLoading = true
      selfBaziError = nil
    }
    let df = DateFormatter()
    df.dateFormat = "yyyy-MM-dd"
    let client = MagicFaceAPIClient(baseURL: apiBaseURL)
    do {
      let result = try await client.fetchBazi(
        birthDate: df.string(from: profile.birthDate),
        birthTime: profile.baziBirthTimeString(),
        gender: profile.gender?.rawValue
      )
      await MainActor.run {
        selfBazi = result
        selfBaziError = nil
        selfBaziLoading = false
        updateRelationResult()
      }
    } catch {
      await MainActor.run {
        selfBazi = nil
        selfBaziError = Self.baziFailureMessage(error)
        selfBaziLoading = false
      }
    }
  }

  private static func baziFailureMessage(_ error: Error) -> String {
    let detail = error.localizedDescription
    return """
    无法连接八字排盘服务（\(MagicFaceAPIConfig.algoEndpointDescription)）。
    请在电脑上启动 MagicFace API（8788 端口），并确保手机与电脑在同一 Wi‑Fi。
    \(detail)
    """
  }

  private func loadPartnerBazi() async {
    if Task.isCancelled { return }
    guard partnerInput.birthDate != nil else { return }
    await MainActor.run {
      partnerBaziLoading = true
      partnerBaziError = nil
    }
    let df = DateFormatter()
    df.dateFormat = "yyyy-MM-dd"
    let client = MagicFaceAPIClient(baseURL: apiBaseURL)
    do {
      guard let birth = partnerInput.birthDate else { return }
      let result = try await client.fetchBazi(
        birthDate: df.string(from: birth),
        birthTime: partnerInput.baziBirthTimeString()
      )
      if Task.isCancelled { return }
      await MainActor.run {
        partnerBazi = result
        partnerBaziLoading = false
        updateRelationResult()
      }
    } catch {
      if Task.isCancelled { return }
      await MainActor.run {
        partnerBaziError = error.localizedDescription
        partnerBaziLoading = false
      }
    }
  }
}
