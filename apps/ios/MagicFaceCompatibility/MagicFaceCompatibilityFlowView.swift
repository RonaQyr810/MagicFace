import PhotosUI
import SwiftUI

/// 立相 — 双人面相适配度匹配流程 UI。
/// 可嵌入 face3dapp 或独立使用。
public struct MagicFaceCompatibilityFlowView: View {
  public var apiBaseURL: String
  public var userId: String
  public var onDismiss: () -> Void

  @State private var step: FlowStep = .intro
  @State private var matchMode: MatchMode = .samePhone
  @State private var autoStartPartnerScan = false
  @State private var selfProfileId: String?
  @State private var partnerProfileId: String?
  @State private var matchResult: MagicFaceAPIClient.MatchResponse?
  @State private var isLoading = false
  @State private var errorMessage: String?
  @State private var inviteCode: String?
  @State private var showInvite = false
  /// 演示数据本地建档（无需后端）。
  @State private var localProfiles: [String: MagicFaceCompatibilityEngine.FaceProfile] = [:]

  public init(apiBaseURL: String = MagicFaceAPIConfig.algoBaseURL, userId: String, onDismiss: @escaping () -> Void) {
    self.apiBaseURL = apiBaseURL
    self.userId = userId
    self.onDismiss = onDismiss
  }

  public var body: some View {
    NavigationView {
      ZStack {
        MagicFacePageBackground()
        content
      }
      .navigationTitle("MagicFace · 面相适配")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        if step == .capturePartner, matchMode == .remote {
          ToolbarItem(placement: .navigationBarTrailing) {
            Button("邀请对方") { showInvite = true }
          }
        }
      }
    }
    .sheet(isPresented: $showInvite) {
      MagicFaceInviteView(
        apiBaseURL: apiBaseURL,
        userId: userId,
        hostProfileId: selfProfileId ?? "",
        hostLocalProfile: selfProfileId.flatMap { localProfiles[$0] },
        onInviteCreated: { code in inviteCode = code }
      )
    }
  }

  @ViewBuilder
  private var content: some View {
    switch step {
    case .intro:
      matchIntroView
    case .captureSelf:
      captureStepView(isSelf: true)
    case .capturePartner:
      captureStepView(isSelf: false)
    case .result:
      if let result = matchResult {
        MagicFaceCompatibilityReportView(result: result, onBack: resetFlow)
      }
    }
    if isLoading {
      Color.black.opacity(0.3).ignoresSafeArea()
      ProgressView("分析中…")
        .padding(24)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
    if let errorMessage {
      Text(errorMessage)
        .font(.footnote)
        .foregroundColor(.red)
        .padding()
    }
  }

  private var matchIntroView: some View {
    VStack(spacing: 28) {
      Spacer()
      Image(systemName: "iphone.and.arrow.forward")
        .font(.system(size: 56))
        .foregroundColor(MagicFaceTheme.purple)
      Text("双人面相匹配")
        .font(.title2.bold())
        .foregroundColor(MagicFaceTheme.textPrimary)
      Text("你现场拍摄，对方照片从相册上传即可匹配。")
        .font(.subheadline)
        .foregroundColor(MagicFaceTheme.textSecondary)
        .multilineTextAlignment(.center)
        .padding(.horizontal, 32)
      Spacer()
      VStack(spacing: 12) {
        Button {
          matchMode = .selfShootPartnerAlbum
          step = .captureSelf
        } label: {
          Label("本人拍摄 · 对方上传照片", systemImage: "camera.badge.ellipsis")
        }
        .buttonStyle(MagicFacePrimaryButtonStyle())

        Button {
          matchMode = .samePhone
          step = .captureSelf
        } label: {
          Label("对方在场 · 同一手机连拍", systemImage: "camera.fill")
        }
        .buttonStyle(MagicFaceSecondaryCaptureButtonStyle())

        Button {
          matchMode = .remote
          step = .captureSelf
        } label: {
          Label("远程邀请 · 对方自行上传", systemImage: "person.2.wave.2")
        }
        .buttonStyle(MagicFaceSecondaryCaptureButtonStyle())
      }
      .padding(.horizontal, 24)
      .padding(.bottom, 32)
    }
  }

  @ViewBuilder
  private func captureStepView(isSelf: Bool) -> some View {
    VStack(spacing: 0) {
      matchProgressHeader(isSelf: isSelf)
      MagicFacePhotoCaptureView(
        userId: userId,
        apiBaseURL: apiBaseURL,
        title: captureTitle(isSelf: isSelf),
        subtitle: captureSubtitle(isSelf: isSelf),
        preferAlbum: !isSelf && matchMode == .selfShootPartnerAlbum,
        allowsAlbum: !(isSelf && matchMode == .selfShootPartnerAlbum),
        allowsScan: isSelf || matchMode != .selfShootPartnerAlbum,
        autoStartScan: !isSelf && autoStartPartnerScan,
        autoStartAlbum: !isSelf && matchMode == .selfShootPartnerAlbum,
        onAutoScanStarted: { autoStartPartnerScan = false },
        onPhotoSelected: { image in
          Task { await uploadProfile(image: image, isSelf: isSelf) }
        },
        onUseDemo: { Task { await useDemoProfile(isSelf: isSelf) } }
      )
    }
  }

  private func matchProgressHeader(isSelf: Bool) -> some View {
    VStack(spacing: 8) {
      HStack(spacing: 8) {
        matchProgressDot(active: true, label: "你")
        Rectangle()
          .fill(isSelf ? MagicFaceTheme.border : MagicFaceTheme.purple)
          .frame(height: 2)
        matchProgressDot(active: !isSelf, label: "对方")
      }
      .padding(.horizontal, 40)
      Text(partnerProgressHint(isSelf: isSelf))
        .font(.caption.weight(.medium))
        .foregroundColor(MagicFaceTheme.textMuted)
    }
    .padding(.top, 16)
    .padding(.bottom, 8)
  }

  private func partnerProgressHint(isSelf: Bool) -> String {
    if isSelf {
      return matchMode == .selfShootPartnerAlbum
        ? "步骤 1 / 2 · 拍摄你的正脸"
        : "步骤 1 / 2"
    }
    switch matchMode {
    case .selfShootPartnerAlbum:
      return "步骤 2 / 2 · 从相册上传对方正脸"
    case .samePhone:
      return "步骤 2 / 2 · 请把手机交给对方"
    case .remote:
      return "步骤 2 / 2 · 上传照片或邀请对方"
    }
  }

  private func matchProgressDot(active: Bool, label: String) -> some View {
    VStack(spacing: 4) {
      Circle()
        .fill(active ? MagicFaceTheme.purple : MagicFaceTheme.border)
        .frame(width: 10, height: 10)
      Text(label)
        .font(.caption2)
        .foregroundColor(active ? MagicFaceTheme.purple : MagicFaceTheme.textMuted)
    }
  }

  private func captureTitle(isSelf: Bool) -> String {
    if isSelf {
      return matchMode == .selfShootPartnerAlbum ? "第 1 步：拍摄你的正脸" : "第 1 步：你的正脸"
    }
    return matchMode == .selfShootPartnerAlbum ? "第 2 步：上传对方正脸" : "第 2 步：对方的正脸"
  }

  private func captureSubtitle(isSelf: Bool) -> String {
    if isSelf {
      if matchMode == .selfShootPartnerAlbum {
        return "请保持正面、光线均匀、无遮挡"
      }
      return "请保持正面、光线均匀；也可从相册上传"
    }
    switch matchMode {
    case .selfShootPartnerAlbum:
      return "从相册选择对方正脸照片（聊天保存、截图均可）"
    case .samePhone:
      return "交给对方现场拍，或点「从相册选择」上传已有照片"
    case .remote:
      return "从相册上传对方照片，或点右上角「邀请对方」"
    }
  }

  private func resetFlow() {
    step = .intro
    matchMode = .samePhone
    selfProfileId = nil
    partnerProfileId = nil
    matchResult = nil
    errorMessage = nil
    localProfiles = [:]
    autoStartPartnerScan = false
    onDismiss()
  }

  private func uploadProfile(image: UIImage, isSelf: Bool) async {
    isLoading = true
    errorMessage = nil
    defer { isLoading = false }
    do {
      let client = MagicFaceAPIClient(baseURL: apiBaseURL)
      let profile = try await client.createProfile(userId: userId, image: image)
      applyProfileId(profile.id, isSelf: isSelf)
    } catch {
      let id = MagicFaceLocalDemo.registerLocalProfile(
        userId: userId, isSelf: isSelf, in: &localProfiles)
      applyProfileId(id, isSelf: isSelf, usedLocalFallback: true)
    }
  }

  private func useDemoProfile(isSelf: Bool) async {
    isLoading = true
    errorMessage = nil
    defer { isLoading = false }
    do {
      let client = MagicFaceAPIClient(baseURL: apiBaseURL)
      let profile = try await client.createProfileFromLandmarks(
        userId: userId,
        landmarks: MagicFaceDemoLandmarks.normalized,
        imageWidth: 300,
        imageHeight: 400
      )
      applyDemoProfileId(profile.id, isSelf: isSelf)
    } catch {
      let id = MagicFaceLocalDemo.registerLocalProfile(
        userId: userId, isSelf: isSelf, in: &localProfiles)
      applyProfileId(id, isSelf: isSelf)
    }
  }

  private func applyProfileId(_ id: String, isSelf: Bool, usedLocalFallback: Bool = false) {
    if isSelf {
      selfProfileId = id
      autoStartPartnerScan = matchMode == .samePhone
      step = .capturePartner
      if usedLocalFallback {
        errorMessage = "后端不可用，已用本地分析继续"
      }
    } else {
      partnerProfileId = id
      Task { await runMatch() }
    }
  }

  private func applyDemoProfileId(_ id: String, isSelf: Bool) {
    applyProfileId(id, isSelf: isSelf)
  }

  private func runMatch() async {
    guard let a = selfProfileId, let b = partnerProfileId else { return }
    isLoading = true
    errorMessage = nil
    defer { isLoading = false }
    if localProfiles[a] != nil || localProfiles[b] != nil {
      if let pa = localProfiles[a], let pb = localProfiles[b] {
        let result = MagicFaceLocalDemo.match(profileAId: a, profileBId: b, profileA: pa, profileB: pb)
        MagicFaceMatchHistoryStore.append(result)
        matchResult = result
        step = .result
        return
      }
      errorMessage = "一方为演示数据、一方为实拍时，请先启动本地 MagicFace API（8788 端口）"
      return
    }
    do {
      let client = MagicFaceAPIClient(baseURL: apiBaseURL)
      let result = try await client.matchProfiles(profileAId: a, profileBId: b)
      MagicFaceMatchHistoryStore.append(result)
      matchResult = result
      step = .result
    } catch {
      errorMessage = error.localizedDescription
    }
  }

  private enum FlowStep {
    case intro, captureSelf, capturePartner, result
  }

  private enum MatchMode {
    case selfShootPartnerAlbum, samePhone, remote
  }
}

// MARK: - Photo Capture

struct MagicFacePhotoCaptureView: View {
  let userId: String
  let apiBaseURL: String
  let title: String
  let subtitle: String
  var preferAlbum: Bool = false
  var allowsAlbum: Bool = true
  var allowsScan: Bool = true
  var autoStartScan: Bool = false
  var autoStartAlbum: Bool = false
  var onAutoScanStarted: (() -> Void)?
  let onPhotoSelected: (UIImage) -> Void
  let onUseDemo: () -> Void

  @State private var showPicker = false
  @State private var showScan = false
  @State private var didAutoStartAlbum = false

  var body: some View {
    VStack(spacing: 24) {
      Spacer()
      Image(systemName: headerIcon)
        .font(.system(size: 64))
        .foregroundColor(MagicFaceTheme.purple)
      Text(title)
        .font(.title2.bold())
        .foregroundColor(MagicFaceTheme.textPrimary)
      Text(subtitle)
        .font(.subheadline)
        .foregroundColor(MagicFaceTheme.textSecondary)
        .multilineTextAlignment(.center)
        .padding(.horizontal, 32)
      Spacer()
      VStack(spacing: 12) {
        if preferAlbum, allowsAlbum {
          albumButton(primary: true)
          if allowsScan { scanButton(primary: false) }
        } else if allowsScan {
          scanButton(primary: true)
          if allowsAlbum { albumButton(primary: false) }
        } else if allowsAlbum {
          albumButton(primary: true)
        }

        Button(action: onUseDemo) {
          Text("使用演示数据")
            .font(.footnote)
            .foregroundColor(MagicFaceTheme.textMuted)
        }
      }
      .padding(.horizontal, 24)
      .padding(.bottom, 32)
    }
    .onAppear {
      if autoStartScan, !showScan, allowsScan {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
          showScan = true
          onAutoScanStarted?()
        }
        return
      }
      guard autoStartAlbum, allowsAlbum, !didAutoStartAlbum else { return }
      didAutoStartAlbum = true
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
        showPicker = true
      }
    }
    .sheet(isPresented: $showPicker) {
      MagicFaceImagePicker(
        onImagePicked: { image in
          showPicker = false
          onPhotoSelected(image)
        },
        onCancel: { showPicker = false }
      )
      .ignoresSafeArea()
    }
    .fullScreenCover(isPresented: $showScan) {
      MagicFaceScanView(
        userId: userId,
        apiBaseURL: apiBaseURL,
        onComplete: { _ in showScan = false },
        onCancel: { showScan = false },
        onPhotoCaptured: { image in
          showScan = false
          onPhotoSelected(image)
        }
      )
    }
  }

  private var headerIcon: String {
    if preferAlbum && allowsAlbum { return "photo.on.rectangle.angled" }
    return "face.smiling"
  }

  @ViewBuilder
  private func scanButton(primary: Bool) -> some View {
    let label = Label("开始拍摄", systemImage: "camera.fill")
    if primary {
      Button { showScan = true } label: { label }
        .buttonStyle(MagicFacePrimaryButtonStyle())
    } else {
      Button { showScan = true } label: { label }
        .buttonStyle(MagicFaceSecondaryCaptureButtonStyle())
    }
  }

  @ViewBuilder
  private func albumButton(primary: Bool) -> some View {
    let label = Label("从相册选择", systemImage: "photo.on.rectangle")
    if primary {
      Button { showPicker = true } label: { label }
        .buttonStyle(MagicFacePrimaryButtonStyle())
    } else {
      Button { showPicker = true } label: { label }
        .buttonStyle(MagicFaceSecondaryCaptureButtonStyle())
    }
  }
}

struct MagicFaceSecondaryCaptureButtonStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.system(size: 16, weight: .medium))
      .foregroundColor(MagicFaceTheme.purple)
      .frame(maxWidth: .infinity)
      .padding(.vertical, 14)
      .background(MagicFaceTheme.surface)
      .overlay(RoundedRectangle(cornerRadius: 14).stroke(MagicFaceTheme.border, lineWidth: 1.3))
      .cornerRadius(14)
      .opacity(configuration.isPressed ? 0.85 : 1)
  }
}

// MARK: - Report View

struct MagicFaceCompatibilityReportView: View {
  let result: MagicFaceAPIClient.MatchResponse
  let onBack: () -> Void

  private var archetypeLabel: String {
    MagicFaceMatchLabels.archetype(result.result.archetype)
  }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        scoreRing
        Text(archetypeLabel)
          .font(.title.bold())
        scoreBreakdown
        reportSection("核心化学反应", result.result.report.chemistry)
        reportSection("能量流动", result.result.report.energyFlow)
        reportSection("黄金时刻", result.result.report.goldenMoments)
        reportSection("风暴预警", result.result.report.stormMoments)
        reportSection("相处建议", result.result.report.advice)
        Text("本分析基于传统相学参考，仅供娱乐与文化探索，不代表现代科学结论。")
          .font(.caption2)
          .foregroundColor(MagicFaceTheme.textMuted)
        Button("完成", action: onBack)
          .buttonStyle(MagicFacePrimaryButtonStyle())
      }
      .padding(20)
    }
    .toolbar(.hidden, for: .navigationBar)
    .toolbar(.hidden, for: .tabBar)
  }

  private var scoreRing: some View {
    ZStack {
      Circle()
        .stroke(MagicFaceTheme.border, lineWidth: 12)
        .frame(width: 140, height: 140)
      Circle()
        .trim(from: 0, to: result.result.overallScore / 100)
        .stroke(MagicFaceTheme.purple, style: StrokeStyle(lineWidth: 12, lineCap: .round))
        .frame(width: 140, height: 140)
        .rotationEffect(.degrees(-90))
      VStack(spacing: 2) {
        Text(String(format: "%.0f", result.result.overallScore))
          .font(.system(size: 36, weight: .bold))
        Text("适配度")
          .font(.caption)
          .foregroundColor(MagicFaceTheme.textMuted)
      }
    }
    .frame(maxWidth: .infinity)
    .padding(.vertical, 8)
  }

  private var scoreBreakdown: some View {
    HStack(spacing: 16) {
      scorePill("互补", result.result.complementScore)
      scorePill("共振", result.result.resonanceScore)
      scorePill("锚点", result.result.anchorScore)
    }
  }

  private func scorePill(_ label: String, _ value: Double) -> some View {
    VStack(spacing: 4) {
      Text(String(format: "%.0f", value))
        .font(.headline)
      Text(label)
        .font(.caption2)
        .foregroundColor(MagicFaceTheme.textMuted)
    }
    .frame(maxWidth: .infinity)
    .padding(.vertical, 10)
    .background(MagicFaceTheme.surface.opacity(0.9))
    .cornerRadius(10)
  }

  private func reportSection(_ title: String, _ body: String) -> some View {
    VStack(alignment: .leading, spacing: 6) {
      Text(title)
        .font(.headline)
      Text(body)
        .font(.subheadline)
        .foregroundColor(MagicFaceTheme.textPrimary.opacity(0.85))
    }
    .padding()
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(MagicFaceTheme.surface.opacity(0.85))
    .cornerRadius(12)
  }
}

// MARK: - Invite View (Phase 2)

struct MagicFaceInviteView: View {
  let apiBaseURL: String
  let userId: String
  let hostProfileId: String
  var hostLocalProfile: MagicFaceCompatibilityEngine.FaceProfile?
  let onInviteCreated: (String) -> Void

  @State private var inviteCode: String?
  @State private var isLocalInvite = false
  @State private var errorMessage: String?
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    NavigationView {
      VStack(spacing: 20) {
        if let code = inviteCode {
          Text("邀请码")
            .font(.headline)
          Text(code)
            .font(.system(size: 32, weight: .bold, design: .monospaced))
          Text(inviteHint(code: code))
            .font(.footnote)
            .foregroundColor(.secondary)
            .multilineTextAlignment(.center)
            .padding()
        } else {
          ProgressView("生成邀请…")
            .task { await createInvite() }
        }
        if let errorMessage {
          Text(errorMessage).foregroundColor(.red).font(.footnote)
        }
        Spacer()
      }
      .padding()
      .navigationTitle("邀请对方")
      .toolbar {
        ToolbarItem(placement: .navigationBarTrailing) {
          Button("关闭") { dismiss() }
        }
      }
    }
  }

  private func inviteHint(code: String) -> String {
    if isLocalInvite {
      return "本地演示模式：邀请码 \(code) 已保存在本机。启动 MagicFace API（8788）后，对方可通过 App 内邀请页 /invite/\(code) 上传照片并完成匹配。"
    }
    return "对方访问 /invite/\(code) 上传照片后即可异步匹配"
  }

  private func createInvite() async {
    guard !hostProfileId.isEmpty else {
      errorMessage = "请先完成自己的面相建档"
      return
    }
    do {
      let client = MagicFaceAPIClient(baseURL: apiBaseURL)
      let invite = try await client.createInvite(hostProfileId: hostProfileId)
      inviteCode = invite.inviteCode
      isLocalInvite = false
      onInviteCreated(invite.inviteCode)
    } catch {
      await createLocalInvite(fallbackReason: error.localizedDescription)
    }
  }

  private func createLocalInvite(fallbackReason: String) async {
    let profile = hostLocalProfile ?? MagicFaceLocalDemo.makeProfile(userId: userId)
    let hostId = hostLocalProfile != nil ? hostProfileId : UUID().uuidString
    let invite = MagicFaceLocalInviteStore.create(hostProfileId: hostId, hostProfile: profile)
    inviteCode = invite.inviteCode
    isLocalInvite = true
    onInviteCreated(invite.inviteCode)
    errorMessage = "后端不可用，已生成本地演示邀请码"
    _ = fallbackReason
  }
}

// MARK: - Image Picker

/// 系统相册选择器 — 使用 PHPicker，取消/关闭时能正确 dismiss SwiftUI 弹层。
struct MagicFaceImagePicker: UIViewControllerRepresentable {
  var onImagePicked: (UIImage) -> Void
  var onCancel: (() -> Void)?

  init(onImagePicked: @escaping (UIImage) -> Void, onCancel: (() -> Void)? = nil) {
    self.onImagePicked = onImagePicked
    self.onCancel = onCancel
  }

  func makeUIViewController(context: Context) -> PHPickerViewController {
    var config = PHPickerConfiguration(photoLibrary: .shared())
    config.filter = .images
    config.selectionLimit = 1
    config.preferredAssetRepresentationMode = .current
    let picker = PHPickerViewController(configuration: config)
    picker.delegate = context.coordinator
    return picker
  }

  func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

  func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

  final class Coordinator: NSObject, PHPickerViewControllerDelegate {
    let parent: MagicFaceImagePicker

    init(parent: MagicFaceImagePicker) {
      self.parent = parent
    }

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
      guard let result = results.first else {
        DispatchQueue.main.async { self.parent.onCancel?() }
        return
      }

      let provider = result.itemProvider
      guard provider.canLoadObject(ofClass: UIImage.self) else {
        DispatchQueue.main.async { self.parent.onCancel?() }
        return
      }

      provider.loadObject(ofClass: UIImage.self) { object, _ in
        DispatchQueue.main.async {
          if let image = object as? UIImage {
            self.parent.onImagePicked(image)
          } else {
            self.parent.onCancel?()
          }
        }
      }
    }
  }
}

// MARK: - Demo Landmarks

enum MagicFaceDemoLandmarks {
  static let normalized: [[Double]] = {
    var pts: [[Double]] = Array(repeating: [0.5, 0.5], count: 478)
    pts[1] = [0.5, 0.45]
    pts[6] = [0.48, 0.42]
    pts[94] = [0.5, 0.52]
    pts[13] = [0.5, 0.55]
    pts[17] = [0.5, 0.58]
    pts[61] = [0.42, 0.56]
    pts[291] = [0.58, 0.56]
    pts[152] = [0.5, 0.72]
    pts[107] = [0.38, 0.38]
    pts[336] = [0.62, 0.38]
    pts[133] = [0.44, 0.43]
    pts[362] = [0.56, 0.43]
    pts[33] = [0.36, 0.42]
    pts[263] = [0.64, 0.42]
    pts[162] = [0.28, 0.36]
    pts[356] = [0.72, 0.36]
    pts[234] = [0.30, 0.48]
    pts[454] = [0.70, 0.48]
    pts[172] = [0.32, 0.62]
    pts[397] = [0.68, 0.62]
    pts[10] = [0.5, 0.22]
    pts[151] = [0.5, 0.35]
    pts[31] = [0.46, 0.48]
    pts[35] = [0.54, 0.48]
    return pts
  }()
}
