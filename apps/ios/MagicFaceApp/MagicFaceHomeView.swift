import SwiftUI

/// 面相首页 — 引导进入扫描或相册分析，可查看历史报告。
public struct MagicFaceHomeView: View {
  let userId: String
  let apiBaseURL: String
  let onOpenScan: () -> Void
  let onOpenReport: (MagicFaceSingleFaceReport) -> Void
  let onOpenMatch: (MagicFaceAPIClient.MatchResponse) -> Void

  @State private var showPicker = false
  @State private var showHistory = false
  @State private var showMatchHistory = false
  @State private var loading = false
  @State private var error: String?
  @State private var faceHistoryCount = 0
  @State private var matchHistoryCount = 0
  @State private var userProfile = MagicFaceUserProfileStore.load() ?? MagicFaceUserProfile()
  @State private var userBazi: MagicFaceAPIClient.BaziResponse?

  public init(
    userId: String,
    apiBaseURL: String,
    onOpenScan: @escaping () -> Void,
    onOpenReport: @escaping (MagicFaceSingleFaceReport) -> Void,
    onOpenMatch: @escaping (MagicFaceAPIClient.MatchResponse) -> Void
  ) {
    self.userId = userId
    self.apiBaseURL = apiBaseURL
    self.onOpenScan = onOpenScan
    self.onOpenReport = onOpenReport
    self.onOpenMatch = onOpenMatch
  }

  public var body: some View {
    ScrollView {
      VStack(spacing: 24) {
        header
        dailyFortuneCard
        actionGrid
        historySection
        matchHistorySection
        if loading { ProgressView("分析中…").padding(.top, 8) }
        if let error {
          Text(error).font(.footnote).foregroundColor(MagicFaceTheme.error).multilineTextAlignment(.center)
        }
      }
      .padding(.horizontal, 20)
      .padding(.bottom, 32)
    }
    .magicFacePageBackground()
    .navigationBarHidden(true)
    .onAppear {
      refreshHistoryCounts()
      userProfile = MagicFaceUserProfileStore.load() ?? userProfile
      Task { await loadUserBazi() }
    }
    .sheet(isPresented: $showPicker) {
      MagicFaceImagePicker(
        onImagePicked: { image in
          showPicker = false
          Task { await analyzePhoto(image) }
        },
        onCancel: { showPicker = false }
      )
      .ignoresSafeArea()
    }
    .sheet(isPresented: $showHistory) {
      MagicFaceReportHistoryView(
        onOpenReport: { report in
          showHistory = false
          onOpenReport(report)
        },
        onClose: {
          showHistory = false
          refreshHistoryCounts()
        }
      )
      .presentationDetents([.large])
      .presentationDragIndicator(.visible)
    }
    .sheet(isPresented: $showMatchHistory) {
      MagicFaceMatchHistoryView(
        onOpenMatch: { match in
          showMatchHistory = false
          onOpenMatch(match)
        },
        onClose: {
          showMatchHistory = false
          refreshHistoryCounts()
        }
      )
      .presentationDetents([.large])
      .presentationDragIndicator(.visible)
    }
  }

  private var dailyFortuneCard: some View {
    let fortune = MagicFaceDailyFortuneEngine.fortune(
      profile: userProfile,
      bazi: userBazi
    )
    let dateText = {
      let f = DateFormatter()
      f.locale = Locale(identifier: "zh_CN")
      f.dateFormat = "yyyy年M月d日 · EEEE"
      return f.string(from: fortune.date)
    }()

    return VStack(alignment: .leading, spacing: 14) {
      HStack {
        Image(systemName: "sun.max.fill")
          .foregroundColor(MagicFaceTheme.purple)
        Text("每日运势")
          .font(.headline)
        Spacer()
        Text(dateText)
          .font(.caption2)
          .foregroundColor(MagicFaceTheme.textMuted)
      }

      Text(fortune.headline)
        .font(.title3.bold())
        .foregroundColor(MagicFaceTheme.purple)

      Text(fortune.basis)
        .font(.caption2)
        .foregroundColor(MagicFaceTheme.textMuted)

      HStack(spacing: 4) {
        Text("综合")
          .font(.caption)
          .foregroundColor(MagicFaceTheme.textMuted)
        HStack(spacing: 2) {
          ForEach(0..<5, id: \.self) { i in
            Image(systemName: i < fortune.overallStars ? "star.fill" : "star")
              .font(.caption2)
              .foregroundColor(i < fortune.overallStars ? MagicFaceTheme.purple : MagicFaceTheme.textMuted.opacity(0.35))
          }
        }
      }

      Text(fortune.summary)
        .font(.subheadline)
        .foregroundColor(MagicFaceTheme.textSecondary)
        .fixedSize(horizontal: false, vertical: true)

      HStack(spacing: 8) {
        ForEach(fortune.categories) { cat in
          VStack(spacing: 4) {
            Text(cat.name)
              .font(.caption2)
              .foregroundColor(MagicFaceTheme.textMuted)
            HStack(spacing: 1) {
              ForEach(0..<cat.stars, id: \.self) { _ in
                Image(systemName: "star.fill")
                  .font(.system(size: 7))
                  .foregroundColor(MagicFaceTheme.purple.opacity(0.85))
              }
            }
          }
          .frame(maxWidth: .infinity)
        }
      }

      HStack(spacing: 16) {
        Label("幸运色 \(fortune.luckyColor)", systemImage: "paintpalette.fill")
        Label("幸运数 \(fortune.luckyNumber)", systemImage: "number")
      }
      .font(.caption)
      .foregroundColor(MagicFaceTheme.textMuted)
    }
    .magicFaceCard()
  }

  private var header: some View {
    VStack(spacing: 12) {
      MagicFaceBrandLogo(size: 72, cornerRadius: 18)
      MagicFaceBrandTitle(.header)
      Text("探索您的用户画像")
        .font(.subheadline)
        .foregroundColor(MagicFaceTheme.textMuted)
    }
    .frame(maxWidth: .infinity)
    .padding(.top, 4)
    .padding(.bottom, 4)
  }

  private var actionGrid: some View {
    VStack(spacing: 12) {
      Button(action: onOpenScan) {
        actionRow(
          icon: "viewfinder.circle.fill",
          title: "3D 面相扫描",
          subtitle: "推荐 · 精度更高"
        )
      }
      .buttonStyle(.plain)

      Button { showPicker = true } label: {
        actionRow(
          icon: "photo.on.rectangle.angled",
          title: "从相册选择",
          subtitle: "正脸清晰、光线均匀"
        )
      }
      .buttonStyle(.plain)
    }
  }

  private var historySection: some View {
    Button { showHistory = true } label: {
      HStack(spacing: 14) {
        ZStack {
          RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(MagicFaceTheme.lavenderBg)
            .frame(width: 44, height: 44)
          Image(systemName: "clock.arrow.circlepath")
            .font(.system(size: 22))
            .foregroundColor(MagicFaceTheme.purple)
        }

        VStack(alignment: .leading, spacing: 4) {
          Text("历史报告")
            .font(.headline)
            .foregroundColor(MagicFaceTheme.textPrimary)
          Text(faceHistoryCount > 0 ? "共 \(faceHistoryCount) 份面相报告" : "查看过往分析记录")
            .font(.caption)
            .foregroundColor(MagicFaceTheme.textMuted)
        }

        Spacer()

        Image(systemName: "chevron.right")
          .font(.caption)
          .foregroundColor(MagicFaceTheme.textMuted)
      }
      .padding(16)
      .background(MagicFaceTheme.surfaceCard)
      .cornerRadius(14)
      .shadow(color: MagicFaceTheme.purpleDeep.opacity(0.06), radius: 6, y: 2)
    }
    .buttonStyle(.plain)
  }

  private var matchHistorySection: some View {
    Button { showMatchHistory = true } label: {
      HStack(spacing: 14) {
        ZStack {
          RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(MagicFaceTheme.lavenderBg)
            .frame(width: 44, height: 44)
          Image(systemName: "heart.text.square")
            .font(.system(size: 22))
            .foregroundColor(MagicFaceTheme.purple)
        }

        VStack(alignment: .leading, spacing: 4) {
          Text("匹配历史")
            .font(.headline)
            .foregroundColor(MagicFaceTheme.textPrimary)
          Text(matchHistoryCount > 0 ? "共 \(matchHistoryCount) 份适配报告" : "查看双人匹配记录")
            .font(.caption)
            .foregroundColor(MagicFaceTheme.textMuted)
        }

        Spacer()

        Image(systemName: "chevron.right")
          .font(.caption)
          .foregroundColor(MagicFaceTheme.textMuted)
      }
      .padding(16)
      .background(MagicFaceTheme.surfaceCard)
      .cornerRadius(14)
      .shadow(color: MagicFaceTheme.purpleDeep.opacity(0.06), radius: 6, y: 2)
    }
    .buttonStyle(.plain)
  }

  private func actionRow(icon: String, title: String, subtitle: String) -> some View {
    HStack(spacing: 14) {
      Image(systemName: icon)
        .font(.system(size: 28))
        .foregroundColor(MagicFaceTheme.purple)
        .frame(width: 44)
      VStack(alignment: .leading, spacing: 4) {
        Text(title).font(.headline)
        Text(subtitle).font(.caption).foregroundColor(MagicFaceTheme.textMuted)
      }
      Spacer()
      Image(systemName: "chevron.right")
        .font(.caption)
        .foregroundColor(MagicFaceTheme.textMuted)
    }
    .padding(16)
    .background(MagicFaceTheme.surfaceCard)
    .cornerRadius(14)
    .shadow(color: MagicFaceTheme.purpleDeep.opacity(0.06), radius: 6, y: 2)
  }

  private func refreshHistoryCounts() {
    faceHistoryCount = MagicFaceReportHistoryStore.loadAll().count
    matchHistoryCount = MagicFaceMatchHistoryStore.loadAll().count
  }

  private func loadUserBazi() async {
    let df = DateFormatter()
    df.dateFormat = "yyyy-MM-dd"
    let client = MagicFaceAPIClient(baseURL: apiBaseURL)
    userBazi = try? await client.fetchBazi(
      birthDate: df.string(from: userProfile.birthDate),
      birthTime: userProfile.baziBirthTimeString(),
      gender: userProfile.gender?.rawValue
    )
  }

  private func finalizeReport(_ base: MagicFaceSingleFaceReport) async -> MagicFaceSingleFaceReport {
    await MagicFacePersonalProfileAnalysis.enrich(
      base,
      profile: MagicFaceUserProfileStore.load(),
      apiBaseURL: apiBaseURL
    )
  }

  private func analyzePhoto(_ image: UIImage) async {
    loading = true
    error = nil
    defer { loading = false }
    do {
      #if canImport(huaga_scan3d)
      let output = HGFaceBeautyProportionAnalysis.analyze(uprightPortrait: image)
      let profile = MagicFaceCompatibilityEngine.profile(userId: userId, from: output)
      let report = await finalizeReport(MagicFaceSingleFaceReport.from(profile: profile))
      MagicFaceReportHistoryStore.append(report)
      refreshHistoryCounts()
      onOpenReport(report)
      #else
      let client = MagicFaceAPIClient(baseURL: apiBaseURL)
      let created = try await client.createProfile(userId: userId, image: image)
      let base: MagicFaceSingleFaceReport
      if let analysis = try? await client.singleAnalysis(profileId: created.id) {
        base = MagicFaceSingleFaceReport.from(analysis: analysis)
      } else {
        base = MagicFaceSingleFaceReport.demo()
      }
      let report = await finalizeReport(base)
      MagicFaceReportHistoryStore.append(report)
      refreshHistoryCounts()
      onOpenReport(report)
      #endif
    } catch {
      self.error = error.localizedDescription
    }
  }
}

#if canImport(huaga_scan3d)
import huaga_scan3d
#endif
