import AVKit
import SwiftUI

// MARK: - 扫描小贴士（复用 face3dapp 结构，立相紫粉配色）

enum MagicFaceScanTipsStorage {
  private static let suppressAutoPresentKey = "magicface.scanTipsSuppressAuto"

  static var suppressesAutoPresent: Bool {
    UserDefaults.standard.bool(forKey: suppressAutoPresentKey)
  }

  static func setSuppressAutoPresent(_ value: Bool) {
    UserDefaults.standard.set(value, forKey: suppressAutoPresentKey)
  }
}

/// 扫描页右下角「?」入口。
struct MagicFaceScanTipsEntryButton: View {
  var action: () -> Void

  var body: some View {
    Button(action: action) {
      ZStack {
        Circle()
          .fill(MagicFaceTheme.primaryButtonGradient)
        Circle()
          .strokeBorder(Color.white.opacity(0.92), lineWidth: 2.5)
        Image(systemName: "questionmark")
          .font(.system(size: 17, weight: .bold))
          .foregroundColor(.white)
      }
      .frame(width: 44, height: 44)
      .shadow(color: MagicFaceTheme.purpleDeep.opacity(0.35), radius: 6, x: 0, y: 3)
    }
    .buttonStyle(.plain)
    .accessibilityLabel("扫描小贴士")
  }
}

/// 首次扫描前全屏蒙层 + 可滑动两页（图片要点 / 演示视频）。
struct MagicFaceScanTipsSheet: View {
  @Binding var dontShowAgain: Bool
  var onClose: () -> Void
  var onStartScan: () -> Void

  @State private var tipsPageIndex = 0
  @State private var imageScrollOffset: CGFloat = 0
  @State private var videoTipsPageActive = false

  private let headerFill = MagicFaceTheme.pinkLight.opacity(0.85)
  private let cardShadow = MagicFaceTheme.purple.opacity(0.22)
  private let pagerHeight: CGFloat = 300

  var body: some View {
    ZStack {
      Color.black.opacity(0.2)
        .ignoresSafeArea()
        .onTapGesture { onClose() }

      VStack(spacing: 0) {
        header
        tipsPager
        tipsPageIndicator
        footer
      }
      .frame(maxWidth: 320)
      .background(
        RoundedRectangle(cornerRadius: 32, style: .continuous)
          .fill(Color.white.opacity(0.95))
      )
      .overlay(
        RoundedRectangle(cornerRadius: 32, style: .continuous)
          .stroke(MagicFaceTheme.border, lineWidth: 1)
      )
      .shadow(color: cardShadow, radius: 30, x: 0, y: 20)
      .padding(.horizontal, 28)
    }
    .transition(.opacity.combined(with: .scale(scale: 0.96)))
    .zIndex(200)
  }

  private var tipsPager: some View {
    TabView(selection: $tipsPageIndex) {
      imageTipsPage.tag(0)
      videoTipsPage.tag(1)
    }
    .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
    .frame(height: pagerHeight)
    .onChange(of: tipsPageIndex) { index in
      videoTipsPageActive = index == 1
    }
  }

  private var imageTipsPage: some View {
    ZStack(alignment: .trailing) {
      ScrollView(showsIndicators: false) {
        VStack(spacing: 0) {
          faceScanTipsScrollOffsetProbe
          Image("scan_precautions")
            .resizable()
            .scaledToFit()
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 12)
            .padding(.top, 8)
            .accessibilityLabel("扫描姿势正确与错误示例")
          VStack(alignment: .leading, spacing: 12) {
            tipRow(emoji: "💡", text: "光线均匀，无阴影遮挡")
            tipRow(emoji: "👓", text: "身体端正，双肩放平")
            tipRow(emoji: "🔄", text: "露出额头 眉毛 双耳，头发用发箍固定")
          }
          .padding(.horizontal, 20)
          .padding(.top, 12)
          HStack(alignment: .top, spacing: 8) {
            Image(systemName: "info.circle.fill")
              .font(.system(size: 16))
              .foregroundColor(MagicFaceTheme.purple)
            Text("请按照要求操作，避免影响扫描效果！")
              .font(.system(size: 13, weight: .medium))
              .foregroundColor(MagicFaceTheme.purpleDeep)
              .fixedSize(horizontal: false, vertical: true)
          }
          .padding(.horizontal, 20)
          .padding(.top, 10)
          .padding(.bottom, 8)
        }
      }
      .coordinateSpace(name: "magicFaceScanTipsScroll")

      Capsule()
        .fill(MagicFaceTheme.textMuted.opacity(0.22))
        .overlay(alignment: .top) {
          Capsule()
            .fill(MagicFaceTheme.purple.opacity(0.72))
            .frame(height: 48)
            .padding(.top, 6)
        }
        .frame(width: 3, height: pagerHeight - 24)
        .padding(.trailing, 8)
        .opacity(imageScrollOffset >= -6 ? 1 : 0)
        .animation(.easeOut(duration: 0.2), value: imageScrollOffset)
        .allowsHitTesting(false)
    }
    .onPreferenceChange(MagicFaceScanTipsScrollOffsetKey.self) { imageScrollOffset = $0 }
  }

  private var faceScanTipsScrollOffsetProbe: some View {
    GeometryReader { geo in
      Color.clear
        .preference(
          key: MagicFaceScanTipsScrollOffsetKey.self,
          value: geo.frame(in: .named("magicFaceScanTipsScroll")).minY
        )
    }
    .frame(height: 0)
  }

  private var videoTipsPage: some View {
    VStack(alignment: .leading, spacing: 10) {
      Text("观看演示视频")
        .font(.system(size: 14))
        .foregroundColor(MagicFaceTheme.textPrimary)
        .padding(.horizontal, 20)
        .padding(.top, 8)

      MagicFaceScanTipsDemoVideoView(isActive: videoTipsPageActive)
        .frame(maxWidth: .infinity)
        .frame(height: 245)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal, 12)

      Spacer(minLength: 0)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    .onAppear { videoTipsPageActive = true }
    .onDisappear { videoTipsPageActive = false }
  }

  private var tipsPageIndicator: some View {
    HStack(spacing: 8) {
      ForEach(0..<2, id: \.self) { index in
        Circle()
          .fill(index == tipsPageIndex ? MagicFaceTheme.purple : MagicFaceTheme.textMuted.opacity(0.35))
          .frame(width: 4, height: 4)
      }
    }
    .padding(.top, 8)
    .padding(.bottom, 4)
    .animation(.easeInOut(duration: 0.2), value: tipsPageIndex)
  }

  private var header: some View {
    HStack(spacing: 12) {
      ZStack {
        Circle()
          .fill(MagicFaceTheme.brandGradient)
          .frame(width: 40, height: 40)
        Image(systemName: "face.smiling")
          .font(.system(size: 18, weight: .semibold))
          .foregroundColor(.white)
      }
      Text("扫描小贴士")
        .font(.system(size: 18, weight: .bold))
        .foregroundColor(MagicFaceTheme.textPrimary)
      Spacer(minLength: 0)
      Button(action: onClose) {
        Image(systemName: "xmark")
          .font(.system(size: 14, weight: .semibold))
          .foregroundColor(MagicFaceTheme.textSecondary)
          .frame(width: 32, height: 32)
          .background(Circle().fill(MagicFaceTheme.lavenderBg))
      }
      .buttonStyle(.plain)
      .accessibilityLabel("关闭")
    }
    .padding(.horizontal, 20)
    .padding(.top, 20)
    .padding(.bottom, 16)
    .background(headerFill)
    .clipShape(MagicFaceRoundedCornerShape(corners: [.topLeft, .topRight], radius: 32))
  }

  private func tipRow(emoji: String, text: String) -> some View {
    HStack(alignment: .top, spacing: 12) {
      Text(emoji)
        .font(.system(size: 14))
        .frame(width: 24, height: 24)
        .background(Circle().fill(MagicFaceTheme.lavenderBg))
      Text(text)
        .font(.system(size: 14))
        .foregroundColor(MagicFaceTheme.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
      Spacer(minLength: 0)
    }
  }

  private var footer: some View {
    VStack(spacing: 14) {
      Button(action: onStartScan) {
        Text("开始扫描")
          .font(.system(size: 16, weight: .semibold))
          .foregroundColor(.white)
          .frame(maxWidth: .infinity)
          .padding(.vertical, 12)
          .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
              .fill(MagicFaceTheme.primaryButtonGradient)
          )
          .shadow(color: MagicFaceTheme.purpleDeep.opacity(0.25), radius: 10, x: 0, y: 4)
      }
      .buttonStyle(.plain)

      Button(action: { dontShowAgain.toggle() }) {
        HStack(spacing: 8) {
          Image(systemName: dontShowAgain ? "checkmark.square.fill" : "square")
            .font(.system(size: 16))
            .foregroundColor(dontShowAgain ? MagicFaceTheme.purple : MagicFaceTheme.textMuted)
          Text("不再提示")
            .font(.system(size: 12, weight: .medium))
            .foregroundColor(MagicFaceTheme.textMuted)
        }
      }
      .buttonStyle(.plain)
    }
    .padding(.horizontal, 20)
    .padding(.top, 16)
    .padding(.bottom, 22)
  }
}

// MARK: - 快门按钮（复用 face3dapp 布局，立相配色）

struct MagicFaceScanShutterButton: View {
  var title: String
  var systemImage: String
  var action: () -> Void

  init(title: String = "拍摄", systemImage: String = "camera.fill", action: @escaping () -> Void) {
    self.title = title
    self.systemImage = systemImage
    self.action = action
  }

  var body: some View {
    Button(action: action) {
      VStack(spacing: 8) {
        ZStack {
          Circle()
            .stroke(Color.white.opacity(0.85), lineWidth: 5)
            .frame(width: 74, height: 74)
          Circle()
            .fill(MagicFaceTheme.primaryButtonGradient)
            .frame(width: 58, height: 58)
          Image(systemName: systemImage)
            .font(.system(size: 24, weight: .bold))
            .foregroundColor(.white)
        }
        .shadow(color: MagicFaceTheme.purpleDeep.opacity(0.4), radius: 8, x: 0, y: 2)
        Text(title)
          .font(.system(size: 15, weight: .semibold))
          .foregroundColor(.white)
      }
    }
    .buttonStyle(.plain)
    .accessibilityLabel(title)
  }
}

/// 前置 idle 椭圆取景框 + 提示文案。
struct MagicFaceScanOvalOverlay: View {
  var hint: String
  var placementGood: Bool

  var body: some View {
    GeometryReader { geo in
      let w = min(geo.size.width * 0.78, geo.size.height * 0.38)
      let h = w * 1.32
      let cx = geo.size.width * 0.5
      let cy = geo.size.height * 0.36

      ZStack {
        Ellipse()
          .stroke(placementGood ? Color.green.opacity(0.85) : MagicFaceTheme.purpleLight, lineWidth: 2.5)
          .frame(width: w, height: h)
          .position(x: cx, y: cy)
          .shadow(color: Color.black.opacity(0.25), radius: 1, x: 0, y: 0)

        VStack(spacing: 6) {
          Spacer().frame(height: cy + h * 0.5 + 10)
          if !hint.isEmpty {
            Text(hint)
              .font(.system(size: 20, weight: .bold))
              .foregroundColor(placementGood ? Color.green.opacity(0.9) : .white)
              .multilineTextAlignment(.center)
              .padding(.horizontal, 28)
          }
          Spacer(minLength: 120)
        }
        .allowsHitTesting(false)
      }
      .frame(width: geo.size.width, height: geo.size.height)
    }
    .allowsHitTesting(false)
  }
}

// MARK: - 演示视频

private enum MagicFaceScanTipsDemoVideoBundle {
  static func resolvedURL() -> URL? {
    for name in ["scan_movement_demo", "演示视频"] {
      if let url = Bundle.main.url(forResource: name, withExtension: "mp4") {
        return url
      }
    }
    return Bundle.main.urls(forResourcesWithExtension: "mp4", subdirectory: nil)?.first
  }
}

private struct MagicFaceScanTipsDemoVideoView: UIViewRepresentable {
  var isActive: Bool

  func makeCoordinator() -> Coordinator { Coordinator() }

  func makeUIView(context: Context) -> MagicFaceLoopingDemoPlayerUIView {
    let view = MagicFaceLoopingDemoPlayerUIView()
    view.configureFromBundleIfNeeded()
    return view
  }

  func updateUIView(_ uiView: MagicFaceLoopingDemoPlayerUIView, context: Context) {
    uiView.configureFromBundleIfNeeded()
    if context.coordinator.lastActive != isActive {
      context.coordinator.lastActive = isActive
      uiView.setPlaying(isActive)
    }
  }

  final class Coordinator {
    var lastActive = false
  }
}

private final class MagicFaceLoopingDemoPlayerUIView: UIView {
  private var player: AVQueuePlayer?
  private var looper: AVPlayerLooper?
  private var configuredURL: URL?
  private let placeholderLabel = UILabel()

  override init(frame: CGRect) {
    super.init(frame: frame)
    placeholderLabel.text = "演示视频暂未打包\n可在 Xcode 中加入 scan_movement_demo.mp4"
    placeholderLabel.font = .systemFont(ofSize: 13)
    placeholderLabel.textColor = UIColor(MagicFaceTheme.textMuted)
    placeholderLabel.textAlignment = .center
    placeholderLabel.numberOfLines = 0
    addSubview(placeholderLabel)
    backgroundColor = UIColor(MagicFaceTheme.lavenderBg)
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override class var layerClass: AnyClass { AVPlayerLayer.self }

  override func layoutSubviews() {
    super.layoutSubviews()
    playerLayer?.frame = bounds
    placeholderLabel.frame = bounds.insetBy(dx: 12, dy: 12)
  }

  func configureFromBundleIfNeeded() {
    guard let url = MagicFaceScanTipsDemoVideoBundle.resolvedURL() else {
      placeholderLabel.isHidden = false
      return
    }
    guard configuredURL != url else { return }

    player?.pause()
    player = nil
    looper = nil
    configuredURL = url

    let item = AVPlayerItem(url: url)
    let queuePlayer = AVQueuePlayer(playerItem: item)
    queuePlayer.isMuted = true
    looper = AVPlayerLooper(player: queuePlayer, templateItem: item)
    player = queuePlayer
    playerLayer?.videoGravity = .resizeAspectFill
    playerLayer?.player = queuePlayer
    placeholderLabel.isHidden = true
  }

  func setPlaying(_ playing: Bool) {
    guard let player else { return }
    if playing { player.play() } else { player.pause() }
  }

  private var playerLayer: AVPlayerLayer? { layer as? AVPlayerLayer }
}

private struct MagicFaceScanTipsScrollOffsetKey: PreferenceKey {
  static var defaultValue: CGFloat = 0
  static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}

private struct MagicFaceRoundedCornerShape: Shape {
  var corners: UIRectCorner
  var radius: CGFloat

  func path(in rect: CGRect) -> Path {
    Path(
      UIBezierPath(
        roundedRect: rect,
        byRoundingCorners: corners,
        cornerRadii: CGSize(width: radius, height: radius)
      ).cgPath
    )
  }
}
