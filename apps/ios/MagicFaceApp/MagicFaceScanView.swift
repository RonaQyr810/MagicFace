import SwiftUI

/// 面相扫描页 — 接入 face3dapp `HGFaceScanView` 相机预览；无 SDK 时回退相册选图。
public struct MagicFaceScanView: View {
  let userId: String
  let apiBaseURL: String
  let onComplete: (MagicFaceSingleFaceReport) -> Void
  let onCancel: () -> Void
  /// 仅采集照片、不做单人报告分析（双人匹配等场景）。
  var onPhotoCaptured: ((UIImage) -> Void)?

  public init(
    userId: String,
    apiBaseURL: String,
    onComplete: @escaping (MagicFaceSingleFaceReport) -> Void,
    onCancel: @escaping () -> Void,
    onPhotoCaptured: ((UIImage) -> Void)? = nil
  ) {
    self.userId = userId
    self.apiBaseURL = apiBaseURL
    self.onComplete = onComplete
    self.onCancel = onCancel
    self.onPhotoCaptured = onPhotoCaptured
  }

  public var body: some View {
    #if canImport(huaga_scan3d)
    MagicFaceLiveScanView(
      userId: userId,
      apiBaseURL: apiBaseURL,
      onComplete: onComplete,
      onCancel: onCancel,
      onPhotoCaptured: onPhotoCaptured
    )
    #else
    MagicFaceAlbumScanView(
      userId: userId,
      apiBaseURL: apiBaseURL,
      onComplete: onComplete,
      onCancel: onCancel,
      onPhotoCaptured: onPhotoCaptured
    )
    #endif
  }
}

// MARK: - 相册回退（未链接 huaga_scan3d）

private struct MagicFaceAlbumScanView: View {
  let userId: String
  let apiBaseURL: String
  let onComplete: (MagicFaceSingleFaceReport) -> Void
  let onCancel: () -> Void
  var onPhotoCaptured: ((UIImage) -> Void)?

  @State private var showPicker = false
  @State private var loading = false
  @State private var error: String?
  @State private var showScanTipsSheet = false
  @State private var scanTipsDontShowAgainDraft = false
  @State private var scanStep: ScanStep = .front
  @State private var frontImage: UIImage?
  @State private var frontVisual: MagicFaceAPIClient.VisualAnalysisResponse?

  private enum ScanStep {
    case front, side
  }

  var body: some View {
    ZStack {
      Color.black.ignoresSafeArea()

      MagicFaceScanOvalOverlay(
        hint: scanStep == .front
          ? "请将正脸置于椭圆框内，保持稳定"
          : "请转头约 45°，拍摄侧脸轮廓",
        placementGood: false
      )

      VStack(spacing: 0) {
        albumTopBar
        Spacer()
        if loading {
          ProgressView("分析中…")
            .tint(.white)
            .foregroundColor(.white)
            .padding(.bottom, 24)
        }
        if let error {
          Text(error)
            .font(.footnote)
            .foregroundColor(MagicFaceTheme.pinkLight)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
        }
        albumBottomBar
          .padding(.bottom, 28)
      }

      if showScanTipsSheet {
        MagicFaceScanTipsSheet(
          dontShowAgain: $scanTipsDontShowAgainDraft,
          onClose: { dismissScanTips(savePreference: true) },
          onStartScan: {
            dismissScanTips(savePreference: true)
            showPicker = true
          }
        )
      }
    }
    .toolbar(.hidden, for: .tabBar)
    .onAppear {
      if !MagicFaceScanTipsStorage.suppressesAutoPresent {
        showScanTipsSheet = true
      }
    }
    .sheet(isPresented: $showPicker) {
      MagicFaceImagePicker(
        onImagePicked: { image in
          showPicker = false
          handlePickedImage(image)
        },
        onCancel: { showPicker = false }
      )
      .ignoresSafeArea()
    }
  }

  private var albumTopBar: some View {
    HStack {
      Button(action: onCancel) {
        HStack(spacing: 4) {
          Image(systemName: "chevron.left")
          Text("返回")
        }
        .font(.system(size: 17, weight: .semibold))
        .foregroundColor(.white)
      }
      .buttonStyle(.plain)
      Spacer()
      Text("相册模式")
        .font(.caption.weight(.medium))
        .foregroundColor(.white.opacity(0.75))
    }
    .padding(.horizontal, 16)
    .padding(.top, 8)
  }

  private var albumBottomBar: some View {
    HStack(alignment: .center, spacing: 0) {
      MagicFaceScanTipsEntryButton {
        scanTipsDontShowAgainDraft = MagicFaceScanTipsStorage.suppressesAutoPresent
        showScanTipsSheet = true
      }
      .frame(width: 106, alignment: .leading)

      Spacer(minLength: 0)

      MagicFaceScanShutterButton {
        showPicker = true
      }
      .disabled(loading)

      Spacer(minLength: 0)

      if scanStep == .side, frontVisual != nil, let frontImage {
        Button {
          Task {
            let report = MagicFaceSingleFaceReport.from(
              visual: frontVisual!,
              frontImage: frontImage,
              sideImage: nil,
              sideVisual: nil
            )
            await finishReport(report)
          }
        } label: {
          Text("跳过侧脸")
            .font(.caption.weight(.medium))
            .foregroundColor(.white.opacity(0.9))
            .frame(width: 106, height: 50)
        }
        .buttonStyle(.plain)
        .disabled(loading)
      } else if onPhotoCaptured != nil {
        Button { showPicker = true } label: {
          albumAccessoryLabel("相册", systemImage: "photo.on.rectangle")
        }
        .buttonStyle(.plain)
        .disabled(loading)
      } else {
        Color.clear.frame(width: 106, height: 50)
      }
    }
    .padding(.horizontal, 20)
  }

  private func albumAccessoryLabel(_ title: String, systemImage: String) -> some View {
    VStack(spacing: 4) {
      Image(systemName: systemImage)
        .font(.system(size: 22, weight: .medium))
      Text(title)
        .font(.caption2.weight(.medium))
    }
    .foregroundColor(.white)
    .frame(width: 106, height: 50)
  }

  private func handlePickedImage(_ image: UIImage) {
    if let onPhotoCaptured {
      onPhotoCaptured(image)
      return
    }
    Task {
      switch scanStep {
      case .front:
        await analyzeFrontPhoto(image)
      case .side:
        await analyzeSidePhoto(image)
      }
    }
  }

  private func dismissScanTips(savePreference: Bool) {
    if savePreference {
      MagicFaceScanTipsStorage.setSuppressAutoPresent(scanTipsDontShowAgainDraft)
    }
    showScanTipsSheet = false
  }

  private func finishReport(_ report: MagicFaceSingleFaceReport) async {
    let profile = MagicFaceUserProfileStore.load()
    let enriched = await MagicFacePersonalProfileAnalysis.enrich(
      report,
      profile: profile,
      apiBaseURL: apiBaseURL
    )
    MagicFaceReportHistoryStore.append(enriched)
    onComplete(enriched)
  }

  private func analyzeFrontPhoto(_ image: UIImage) async {
    loading = true
    error = nil
    defer { loading = false }
    do {
      let client = MagicFaceAPIClient(baseURL: apiBaseURL)
      let visual = try await client.visualAnalysis(userId: userId, image: image, pose: "front")
      frontImage = image
      frontVisual = visual
      scanStep = .side
    } catch {
      self.error = error.localizedDescription
    }
  }

  private func analyzeSidePhoto(_ image: UIImage) async {
    loading = true
    error = nil
    defer { loading = false }
    guard let frontImage, let frontVisual else {
      error = "请先完成正脸扫描"
      return
    }
    do {
      let client = MagicFaceAPIClient(baseURL: apiBaseURL)
      let sideVisual = try? await client.visualAnalysis(userId: userId, image: image, pose: "side")
      let report = MagicFaceSingleFaceReport.from(
        visual: frontVisual,
        frontImage: frontImage,
        sideImage: image,
        sideVisual: sideVisual
      )
      await finishReport(report)
    } catch {
      let report = MagicFaceSingleFaceReport.from(
        visual: frontVisual,
        frontImage: frontImage,
        sideImage: nil,
        sideVisual: nil
      )
      await finishReport(report)
    }
  }
}

#if canImport(huaga_scan3d)
import huaga_scan3d

// MARK: - 真机 3D 扫描（face3dapp 同款 HGFaceScanView）

private struct MagicFaceLiveScanView: View {
  let userId: String
  let apiBaseURL: String
  let onComplete: (MagicFaceSingleFaceReport) -> Void
  let onCancel: () -> Void
  var onPhotoCaptured: ((UIImage) -> Void)?

  @StateObject private var sharedScan = MagicFaceSharedScanStore()

  var body: some View {
    Group {
      if let controller = sharedScan.controller {
        MagicFaceLiveScanContent(
          scanController: controller,
          userId: userId,
          apiBaseURL: apiBaseURL,
          onComplete: onComplete,
          onCancel: onCancel,
          onPhotoCaptured: onPhotoCaptured
        )
      } else {
        ZStack {
          Color.black.ignoresSafeArea()
          ProgressView("准备扫描…")
            .tint(.white)
            .foregroundColor(.white)
        }
        .onAppear {
          _ = sharedScan.ensureController()
        }
      }
    }
  }
}

private struct MagicFaceLiveScanContent: View {
  @ObservedObject var scanController: HGFaceScanController
  let userId: String
  let apiBaseURL: String
  let onComplete: (MagicFaceSingleFaceReport) -> Void
  let onCancel: () -> Void
  var onPhotoCaptured: ((UIImage) -> Void)?

  @State private var loading = false
  @State private var error: String?
  @State private var showScanTipsSheet = false
  @State private var scanTipsDontShowAgainDraft = false
  @State private var didBootstrap = false
  @State private var scanSurfaceReady = false
  @State private var didStartCameraPreview = false

  @State private var surfaceRenderMode: HGScanView.SurfaceRenderMode = .color
  @State private var dimmCameraImage = false
  @State private var displayMapPoints = false
  @State private var displayAxis = false
  @State private var displayEllipse = false
  @State private var displayFaceView = false
  @State private var displayMask = false
  @State private var maskImage: UIImage?

  private var isTrueDepthScanMode: Bool {
    scanController.cameraFacing == .frontFacing && scanController.useDepthSensor == .stereo
  }

  private var scanViewSurfaceRenderMode: Binding<HGScanView.SurfaceRenderMode> {
    Binding(
      get: {
        if scanController.scanState == .scanning {
          if scanController.cameraFacing == .backFacing {
            return surfaceRenderMode
          }
          return .hidden
        }
        return surfaceRenderMode
      },
      set: { surfaceRenderMode = $0 }
    )
  }

  private var placementHint: String {
    switch scanController.placementHint {
    case .good: return "人脸已对准，请开始扫描"
    case .nearer: return "请离镜头近一点"
    case .furtherAway: return "请离镜头远一点"
    default: return "请将正脸置于椭圆框内，保持稳定"
    }
  }

  var body: some View {
    ZStack {
      Color.black.ignoresSafeArea()

      if scanSurfaceReady {
        GeometryReader { geo in
          HGFaceScanView(
            scanController: scanController,
            surfaceRenderMode: scanViewSurfaceRenderMode,
            dimmCameraImage: $dimmCameraImage,
            displayMapPoints: $displayMapPoints,
            displayAxis: $displayAxis,
            displayEllipse: $displayEllipse,
            displayFaceView: $displayFaceView,
            displayMask: $displayMask,
            maskImage: $maskImage
          )
          .frame(width: geo.size.width, height: geo.size.height)
        }
      }

      if scanController.scanState == .idle,
         scanController.cameraFacing == .frontFacing {
        MagicFaceScanOvalOverlay(
          hint: placementHint,
          placementGood: scanController.placementHint == .good
        )
        .allowsHitTesting(false)
      }

      if scanController.scanState == .idle, !scanController.cameraFeedReady {
        VStack(spacing: 12) {
          ProgressView()
            .tint(MagicFaceTheme.purple)
            .scaleEffect(1.2)
          Text("正在加载相机…")
            .font(.system(size: 14))
            .foregroundColor(MagicFaceTheme.textPrimary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white.opacity(0.88))
      }

      VStack(spacing: 0) {
        liveTopBar
        Spacer()
        if loading {
          ProgressView("分析中…")
            .tint(.white)
            .foregroundColor(.white)
            .padding(.bottom, 24)
        }
        if let error {
          Text(error)
            .font(.footnote)
            .foregroundColor(MagicFaceTheme.pinkLight)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
        }
        liveBottomBar
          .padding(.bottom, 28)
      }

      if showScanTipsSheet {
        MagicFaceScanTipsSheet(
          dontShowAgain: $scanTipsDontShowAgainDraft,
          onClose: { dismissScanTips(savePreference: true) },
          onStartScan: {
            dismissScanTips(savePreference: true)
            startCaptureIfIdle()
          }
        )
      }
    }
    .toolbar(.hidden, for: .tabBar)
    .onAppear {
      guard !didBootstrap else { return }
      didBootstrap = true
      scanController.prepareFaceLandmarkerResourcesIfNeeded()
      MagicFaceScanBootstrap.applyDefaultCamera(scanController: scanController)
      surfaceRenderMode = scanController.cameraFacing == .backFacing ? .stabilityAge : .color
      scanSurfaceReady = true
    }
    .onChange(of: scanSurfaceReady) { ready in
      guard ready, !didStartCameraPreview else { return }
      didStartCameraPreview = true
      DispatchQueue.main.async {
        MagicFaceScanBootstrap.startCameraPreview(scanController: scanController)
        if !MagicFaceScanTipsStorage.suppressesAutoPresent {
          DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            presentScanTipsIfAppropriate()
          }
        }
      }
    }
    .onDisappear {
      scanController.stopScan()
    }
    .onChange(of: scanController.cameraFeedReady) { ready in
      if ready { presentScanTipsIfAppropriate() }
    }
    .onChange(of: scanController.beautyAnalysisPortraitSource) { portrait in
      guard let portrait else { return }
      handleCapturedPortrait(portrait)
    }
    .onChange(of: scanController.beautyAnalysisOutput?.geometry?.faceShapeName) { _ in
      guard let output = scanController.beautyAnalysisOutput else { return }
      if onPhotoCaptured == nil {
        Task { await finishFromBeautyOutput(output) }
      }
    }
  }

  private var liveTopBar: some View {
    HStack {
      Button {
        scanController.stopScan()
        onCancel()
      } label: {
        HStack(spacing: 4) {
          Image(systemName: "chevron.left")
          Text("返回")
        }
        .font(.system(size: 17, weight: .semibold))
        .foregroundColor(.white)
      }
      .buttonStyle(.plain)
      Spacer()
      Text("3D 扫描")
        .font(.caption.weight(.medium))
        .foregroundColor(.white.opacity(0.75))
    }
    .padding(.horizontal, 16)
    .padding(.top, 8)
  }

  private var liveBottomBar: some View {
    HStack(alignment: .center, spacing: 0) {
      MagicFaceScanTipsEntryButton {
        scanTipsDontShowAgainDraft = MagicFaceScanTipsStorage.suppressesAutoPresent
        showScanTipsSheet = true
      }
      .frame(width: 106, alignment: .leading)

      Spacer(minLength: 0)

      Group {
        switch scanController.scanState {
        case .idle:
          MagicFaceScanShutterButton(title: "拍摄") {
            startCaptureIfIdle()
          }
        case .scanning:
          MagicFaceScanShutterButton(title: "结束", systemImage: "stop.fill") {
            scanController.stopScan()
            if let portrait = scanController.beautyAnalysisPortraitSource {
              handleCapturedPortrait(portrait)
            } else if let output = scanController.beautyAnalysisOutput {
              Task { await finishFromBeautyOutput(output) }
            }
          }
        default:
          MagicFaceScanShutterButton(title: "拍摄", action: {})
            .opacity(0.35)
        }
      }
      .disabled(loading)

      Spacer(minLength: 0)

      if onPhotoCaptured != nil {
        Color.clear.frame(width: 106, height: 50)
      } else {
        Color.clear.frame(width: 106, height: 50)
      }
    }
    .padding(.horizontal, 20)
  }

  private func presentScanTipsIfAppropriate() {
    guard !MagicFaceScanTipsStorage.suppressesAutoPresent else { return }
    guard scanController.scanState == .idle else { return }
    guard scanController.cameraFeedReady else { return }
    guard !showScanTipsSheet else { return }
    scanTipsDontShowAgainDraft = false
    showScanTipsSheet = true
  }

  private func dismissScanTips(savePreference: Bool) {
    if savePreference {
      MagicFaceScanTipsStorage.setSuppressAutoPresent(scanTipsDontShowAgainDraft)
    }
    showScanTipsSheet = false
  }

  private func startCaptureIfIdle() {
    guard scanController.scanState == .idle else { return }
    guard scanController.cameraFeedReady else {
      error = "相机尚未就绪，请稍候"
      return
    }
    error = nil
    surfaceRenderMode = scanController.cameraFacing == .backFacing ? .stabilityAge : .color
    scanController.startScan()
  }

  private func handleCapturedPortrait(_ portrait: UIImage) {
    if let onPhotoCaptured {
      scanController.stopScan()
      onPhotoCaptured(portrait)
      return
    }
    guard let output = scanController.beautyAnalysisOutput else { return }
    Task { await finishFromBeautyOutput(output) }
  }

  private func finishFromBeautyOutput(_ output: HGFaceBeautyProportionAnalysis.Output) async {
    guard !loading else { return }
    loading = true
    error = nil
    defer {
      loading = false
      scanController.stopScan()
    }
    let profile = MagicFaceCompatibilityEngine.profile(userId: userId, from: output)
    var report = MagicFaceSingleFaceReport.from(profile: profile)
    let userProfile = MagicFaceUserProfileStore.load()
    report = await MagicFacePersonalProfileAnalysis.enrich(
      report,
      profile: userProfile,
      apiBaseURL: apiBaseURL
    )
    MagicFaceReportHistoryStore.append(report)
    onComplete(report)
  }
}
#endif
