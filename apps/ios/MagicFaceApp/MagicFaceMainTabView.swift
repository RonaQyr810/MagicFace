import SwiftUI

/// 主界面 Tab — 单人分析 / 双人匹配 / 分析 / 我的。
public struct MagicFaceMainTabView: View {
  public var apiBaseURL: String
  public var userId: String
  public var userProfile: MagicFaceUserProfile
  public var onSignOut: () -> Void

  @State private var tab: MainTab = .analysis

  public init(
    apiBaseURL: String,
    userId: String,
    userProfile: MagicFaceUserProfile,
    onSignOut: @escaping () -> Void = {}
  ) {
    self.apiBaseURL = apiBaseURL
    self.userId = userId
    self.userProfile = userProfile
    self.onSignOut = onSignOut
  }

  public var body: some View {
    TabView(selection: $tab) {
      MagicFaceSingleAnalysisTab(apiBaseURL: apiBaseURL, userId: userId)
        .tabItem { Label("面相", systemImage: "face.smiling") }
        .tag(MainTab.analysis)

      MagicFaceCompatibilityFlowView(
        apiBaseURL: apiBaseURL,
        userId: userId,
        onDismiss: {}
      )
      .tabItem { Label("匹配", systemImage: "heart.circle") }
      .tag(MainTab.match)

      MagicFaceAstroTabView(apiBaseURL: apiBaseURL, profile: userProfile)
        .tabItem { Label("分析", systemImage: "sparkles") }
        .tag(MainTab.astro)

      MagicFaceProfileTabView(profile: userProfile, onSignOut: onSignOut)
        .tabItem { Label("我的", systemImage: "person.crop.circle") }
        .tag(MainTab.profile)
    }
    .accentColor(MagicFaceTheme.purple)
  }

  private enum MainTab: Hashable {
    case analysis, match, astro, profile
  }
}

// MARK: - 单人面相分析

struct MagicFaceSingleAnalysisTab: View {
  let apiBaseURL: String
  let userId: String

  @State private var showScan = false
  @State private var report: MagicFaceSingleFaceReport?
  @State private var matchResult: MagicFaceAPIClient.MatchResponse?

  var body: some View {
    NavigationView {
      Group {
        if let matchResult {
          MagicFaceCompatibilityReportView(result: matchResult) {
            self.matchResult = nil
          }
        } else if let report {
          MagicFaceSingleReportView(report: report, apiBaseURL: apiBaseURL) {
            self.report = nil
          }
        } else if showScan {
          MagicFaceScanView(
            userId: userId,
            apiBaseURL: apiBaseURL,
            onComplete: { r in
              report = r
              showScan = false
            },
            onCancel: { showScan = false }
          )
        } else {
          MagicFaceHomeView(
            userId: userId,
            apiBaseURL: apiBaseURL,
            onOpenScan: { showScan = true },
            onOpenReport: { r in
              MagicFaceReportHistoryStore.append(r)
              report = r
            },
            onOpenMatch: { match in
              matchResult = match
            }
          )
        }
      }
    }
    .navigationViewStyle(.stack)
  }
}


// MARK: - 邀请

struct MagicFaceInviteTabView: View {
  let apiBaseURL: String
  let userId: String
  @State private var inviteCode: String?
  @State private var loading = false
  @State private var isLocalInvite = false
  @State private var error: String?

  var body: some View {
    NavigationView {
      VStack(spacing: 20) {
        if let code = inviteCode {
          Text(code)
            .font(.system(size: 36, weight: .bold, design: .monospaced))
          Text(isLocalInvite
            ? "本地演示邀请码，已保存在本机。启动 API 后对方可通过网页完成匹配。"
            : "分享给对方，上传照片后自动匹配")
            .font(.footnote)
            .foregroundColor(MagicFaceTheme.textMuted)
            .multilineTextAlignment(.center)
        } else {
          Button(loading ? "生成中…" : "生成邀请码") {
            Task { await createInvite() }
          }
          .buttonStyle(MagicFacePrimaryButtonStyle())
          .disabled(loading)
        }
        if let error { Text(error).foregroundColor(MagicFaceTheme.error).font(.footnote) }
        Spacer()
      }
      .padding(24)
      .magicFacePageBackground()
      .navigationTitle("邀请匹配")
    }
    .navigationViewStyle(.stack)
  }

  private func createInvite() async {
    loading = true
    error = nil
    defer { loading = false }
    do {
      let client = MagicFaceAPIClient(baseURL: apiBaseURL)
      let demo = try await client.createProfileFromLandmarks(
        userId: userId,
        landmarks: MagicFaceDemoLandmarks.normalized,
        imageWidth: 300,
        imageHeight: 400
      )
      let inv = try await client.createInvite(hostProfileId: demo.id)
      inviteCode = inv.inviteCode
      isLocalInvite = false
    } catch {
      let profile = MagicFaceLocalDemo.makeProfile(userId: userId)
      let hostId = UUID().uuidString
      let inv = MagicFaceLocalInviteStore.create(hostProfileId: hostId, hostProfile: profile)
      inviteCode = inv.inviteCode
      isLocalInvite = true
      self.error = "后端不可用，已生成本地演示邀请码"
    }
  }
}

// MARK: - 我的

struct MagicFaceProfileTabView: View {
  let onSignOut: () -> Void

  @State private var profile: MagicFaceUserProfile
  @State private var showSignOutConfirm = false
  @State private var showEditProfile = false
  @State private var showAvatarPicker = false

  init(profile: MagicFaceUserProfile, onSignOut: @escaping () -> Void) {
    self.onSignOut = onSignOut
    _profile = State(initialValue: profile)
  }

  var body: some View {
    NavigationView {
      VStack(spacing: 0) {
        profileTopBar

        List {
          if let phone = UserDefaults.standard.string(forKey: "magicface.userName"), !phone.isEmpty {
            Section("账号") {
              LabeledContent("手机号", value: phone)
            }
          }
          Section("资料") {
            LabeledContent("昵称", value: profile.nickname.isEmpty ? "—" : profile.nickname)
            LabeledContent("性别", value: profile.gender?.rawValue ?? "—")
            LabeledContent("星座", value: MagicFaceAstroEngine.constellation(for: profile.birthDate).displayName)
            LabeledContent("血型", value: profile.bloodType?.displayName ?? "未填写")
            LabeledContent("MBTI", value: profile.mbti ?? "未填写")
          }
          Section("出生信息") {
            LabeledContent("日期", value: dateString(profile.birthDate))
            LabeledContent("时间", value: profile.birthTimeDisplayText(timeFormatter: birthTimeFormatter))
            LabeledContent("出生地", value: profile.birthplace.isEmpty ? "未填写" : profile.birthplace)
            LabeledContent("现居地", value: profile.currentResidence.isEmpty ? "—" : profile.currentResidence)
          }
          Section {
            Button {
              showSignOutConfirm = true
            } label: {
              HStack {
                Spacer()
                Text("退出登录")
                  .foregroundColor(.red)
                Spacer()
              }
            }
          }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
      }
      .magicFacePageBackground()
      .navigationBarHidden(true)
      .onAppear(perform: reloadProfile)
      .sheet(isPresented: $showEditProfile) {
        MagicFaceProfileSetupView(
          mode: .edit,
          onBack: { showEditProfile = false },
          onComplete: { updated in
            profile = updated
            showEditProfile = false
          }
        )
      }
      .sheet(isPresented: $showAvatarPicker) {
        MagicFaceImagePicker(
          onImagePicked: { image in
            showAvatarPicker = false
            profile.avatarJPEGData = image.jpegData(compressionQuality: 0.85)
            MagicFaceUserProfileStore.save(profile)
          },
          onCancel: { showAvatarPicker = false }
        )
        .ignoresSafeArea()
      }
      .alert("确定退出登录？", isPresented: $showSignOutConfirm) {
        Button("退出登录", role: .destructive) {
          onSignOut()
        }
        Button("取消", role: .cancel) {}
      } message: {
        Text("退出后需重新验证手机号登录。")
      }
    }
    .navigationViewStyle(.stack)
  }

  private func reloadProfile() {
    if let saved = MagicFaceUserProfileStore.load() {
      profile = saved
    }
  }

  /// 顶部资料区 — 点击头像可直接更换。
  private var profileTopBar: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 16) {
        Button { showAvatarPicker = true } label: {
          avatarView
            .frame(width: 72, height: 72)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("更换头像")

        VStack(alignment: .leading, spacing: 6) {
          Text(profile.nickname.isEmpty ? "未设置昵称" : profile.nickname)
            .font(.system(size: 22, weight: .semibold))
            .foregroundColor(MagicFaceTheme.textPrimary)
          if let phone = UserDefaults.standard.string(forKey: "magicface.userName"), !phone.isEmpty {
            Text(phone)
              .font(.subheadline)
              .foregroundColor(MagicFaceTheme.textSecondary)
          }
          Text("点击头像可更换")
            .font(.caption)
            .foregroundColor(MagicFaceTheme.textMuted)
        }

        Spacer(minLength: 0)

        Button("编辑") {
          showEditProfile = true
        }
        .font(.subheadline.weight(.medium))
        .foregroundColor(MagicFaceTheme.purple)
      }
      .padding(.horizontal, 20)
      .padding(.top, 8)
      .padding(.bottom, 4)
    }
  }

  @ViewBuilder
  private var avatarView: some View {
    if let image = profile.avatarImage {
      Image(uiImage: image)
        .resizable()
        .scaledToFill()
        .frame(width: 72, height: 72)
        .clipShape(Circle())
        .overlay(Circle().stroke(Color.white.opacity(0.85), lineWidth: 2))
        .shadow(color: MagicFaceTheme.purpleDeep.opacity(0.14), radius: 8, y: 3)
    } else {
      Circle()
        .fill(MagicFaceTheme.brandGradient)
        .frame(width: 72, height: 72)
        .overlay {
          Image(systemName: "person.fill")
            .font(.system(size: 28))
            .foregroundColor(.white.opacity(0.92))
        }
        .overlay(Circle().stroke(Color.white.opacity(0.85), lineWidth: 2))
    }
  }

  private func dateString(_ d: Date) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "zh-Hans_CN")
    f.dateFormat = "yyyy年M月d日"
    return f.string(from: d)
  }

  private var birthTimeFormatter: DateFormatter {
    let f = DateFormatter()
    f.locale = Locale(identifier: "zh-Hans_CN")
    f.dateFormat = "HH:mm"
    return f
  }
}

#if canImport(huaga_scan3d)
import huaga_scan3d
#endif
