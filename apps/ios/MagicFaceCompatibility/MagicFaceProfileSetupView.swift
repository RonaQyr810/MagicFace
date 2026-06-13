import SwiftUI

/// 完善资料 / 编辑资料 — 注册与头像页复用。
public struct MagicFaceProfileSetupView: View {
  public enum Mode {
    case registration
    case edit
  }

  public var mode: Mode
  public var onBack: () -> Void
  public var onComplete: (MagicFaceUserProfile) -> Void

  @State private var profile = MagicFaceUserProfileStore.load() ?? MagicFaceUserProfile()
  @State private var errorMessage: String?
  @State private var showAvatarPicker = false
  @State private var activeSheet: ProfileSheet?
  @State private var activePolicyDocument: MagicFacePolicyDocument?
  @State private var draftBirthDate = MagicFaceUserProfile.defaultBirthDate
  @State private var draftBirthTime = MagicFaceUserProfile.defaultBirthTime
  @State private var draftGender: MagicFaceUserProfile.Gender = .male
  @State private var draftBloodType: MagicFaceBloodType = .a
  @State private var draftMbti = MagicFaceUserProfile.mbtiOptions[0]
  @State private var draftTimezone = MagicFaceUserProfile.timezoneOptions[0]
  @State private var draftBirthplaceRegion = MagicFaceRegionSelection.default
  @State private var draftResidenceRegion = MagicFaceRegionSelection.default
  @StateObject private var locationService = MagicFaceLocationService()
  @State private var residenceLocateError: String?

  public init(
    mode: Mode = .registration,
    onBack: @escaping () -> Void,
    onComplete: @escaping (MagicFaceUserProfile) -> Void
  ) {
    self.mode = mode
    self.onBack = onBack
    self.onComplete = onComplete
  }

  public var body: some View {
    NavigationView {
      ZStack {
        MagicFacePageBackground()

        ScrollView(showsIndicators: false) {
          VStack(alignment: .leading, spacing: 24) {
            headerSection
            avatarSection
            formCard
            actionSection
          }
          .padding(.horizontal, 20)
          .padding(.top, 8)
          .padding(.bottom, 34)
        }
      }
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .navigationBarLeading) {
          Button(action: onBack) {
            HStack(spacing: 2) {
              Text("‹")
                .font(.system(size: 28, weight: .medium))
              Text("返回")
                .font(.system(size: 17))
            }
            .foregroundColor(Color(red: 0.24, green: 0.21, blue: 0.27))
          }
        }
      }
    }
    .navigationViewStyle(.stack)
    .onAppear {
      profile = MagicFaceUserProfileStore.load() ?? profile
      if profile.nickname.isEmpty,
         let name = UserDefaults.standard.string(forKey: "magicface.userName") {
        profile.nickname = name
      }
    }
    .sheet(item: $activeSheet) { sheet in
      sheetContent(for: sheet)
        .presentationDetents([.height(sheetHeight(for: sheet))])
        .presentationDragIndicator(.visible)
        .applyProfilePickerSheetBackground()
    }
    .onChange(of: activeSheet) { sheet in
      syncDrafts(for: sheet)
    }
    .sheet(isPresented: $showAvatarPicker) {
      MagicFaceImagePicker(
        onImagePicked: { image in
          showAvatarPicker = false
          profile.avatarJPEGData = image.jpegData(compressionQuality: 0.85)
        },
        onCancel: { showAvatarPicker = false }
      )
      .ignoresSafeArea()
    }
    .sheet(item: $activePolicyDocument) { document in
      MagicFacePolicyDocumentSheet(document: document)
    }
  }

  private var headerSection: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(mode == .edit ? "编辑资料" : "完善资料")
        .font(.system(size: 28, weight: .semibold))
        .foregroundColor(MagicFaceTheme.textPrimary)
      Text(mode == .edit ? "更新头像与个人资料" : "填写信息，开启你的面相与分析之旅")
        .font(.system(size: 15))
        .foregroundColor(MagicFaceTheme.textSecondary)
    }
  }

  private var avatarSection: some View {
    VStack(spacing: 12) {
      Button { showAvatarPicker = true } label: {
        ZStack {
          Circle()
            .fill(
              RadialGradient(
                colors: [
                  Color(red: 0.91, green: 0.80, blue: 1.0, opacity: 0.45),
                  Color(red: 1.0, green: 0.87, blue: 0.94, opacity: 0.2),
                  Color.clear,
                ],
                center: .center,
                startRadius: 8,
                endRadius: 58
              )
            )
            .frame(width: 116, height: 116)

          if let image = profile.avatarImage {
            Image(uiImage: image)
              .resizable()
              .scaledToFill()
              .frame(width: 100, height: 100)
              .clipShape(Circle())
              .overlay(
                Circle()
                  .stroke(Color.white.opacity(0.7), lineWidth: 2)
              )
          } else {
            ZStack {
              Circle()
                .fill(
                  LinearGradient(
                    colors: [
                      Color(red: 0.96, green: 0.90, blue: 1.0),
                      Color(red: 1.0, green: 0.93, blue: 0.97),
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                  )
                )
                .frame(width: 100, height: 100)
              Image(systemName: "camera.fill")
                .font(.system(size: 28))
                .foregroundColor(Color(red: 0.77, green: 0.71, blue: 0.96, opacity: 0.85))
            }
          }
        }
      }
      .buttonStyle(.plain)

      Text("点击上传头像")
        .font(.system(size: 13))
        .foregroundColor(Color(red: 0.60, green: 0.63, blue: 0.69))
    }
    .frame(maxWidth: .infinity)
  }

  private var formCard: some View {
    VStack(alignment: .leading, spacing: 0) {
      if let errorMessage {
        Text(errorMessage)
          .font(.footnote)
          .foregroundColor(Color(red: 0.75, green: 0.22, blue: 0.17))
          .padding(.vertical, 8)
          .padding(.horizontal, 12)
          .frame(maxWidth: .infinity, alignment: .leading)
          .background(Color(red: 0.75, green: 0.22, blue: 0.17, opacity: 0.08))
          .cornerRadius(10)
          .padding(.bottom, 16)
      }

      profileTextField(
        label: "昵称",
        placeholder: "输入你的昵称",
        text: $profile.nickname,
        iconStyle: .person
      )
      .padding(.bottom, 16)

      profilePickerField(
        label: "性别",
        value: profile.gender?.rawValue ?? "请选择性别",
        isPlaceholder: profile.gender == nil
      ) {
        activeSheet = .gender
      }

      profilePickerField(
        label: "出生日期",
        value: Self.dateFormatter.string(from: profile.birthDate),
        isPlaceholder: false
      ) {
        activeSheet = .birthDate
      }

      VStack(alignment: .leading, spacing: 4) {
        profilePickerField(
          label: "出生时间",
          value: profile.birthTimeDisplayText(timeFormatter: Self.timeFormatter),
          isPlaceholder: !profile.birthTimeKnown
        ) {
          activeSheet = .birthTime
        }
        Text("不清楚具体时间时，默认按 12:00（午时）排盘")
          .font(.system(size: 12))
          .foregroundColor(MagicFaceTheme.textCaption)
          .padding(.leading, 2)
          .padding(.bottom, 4)
      }

      VStack(alignment: .leading, spacing: 4) {
        profilePickerField(
          label: "出生地",
          value: profile.birthplace.isEmpty ? "选择你的出生地" : profile.birthplace,
          isPlaceholder: profile.birthplace.isEmpty
        ) {
          activeSheet = .birthplace
        }
        Text("可选填，用于时区参考")
          .font(.system(size: 12))
          .foregroundColor(MagicFaceTheme.textCaption)
          .padding(.leading, 2)
          .padding(.bottom, 4)
      }

      VStack(alignment: .leading, spacing: 4) {
        profilePickerField(
          label: "出生地时区",
          value: profile.birthplaceTimezone,
          isPlaceholder: false
        ) {
          activeSheet = .timezone
        }
        Text("根据出生地自动匹配，可手动调整")
          .font(.system(size: 12))
          .foregroundColor(MagicFaceTheme.textCaption)
          .padding(.leading, 2)
          .padding(.bottom, 4)
      }

      currentResidenceField

      profilePickerField(
        label: "血型",
        value: profile.bloodType?.displayName ?? "选择血型",
        isPlaceholder: profile.bloodType == nil
      ) {
        activeSheet = .bloodType
      }

      VStack(alignment: .leading, spacing: 4) {
        profilePickerField(
          label: "人格类型 MBTI",
          value: profile.mbti ?? "选择人格类型",
          isPlaceholder: profile.mbti == nil,
          showsDivider: false
        ) {
          activeSheet = .mbti
        }
        Text("可选填，用于性格分析参考")
          .font(.system(size: 12))
          .foregroundColor(MagicFaceTheme.textCaption)
          .padding(.leading, 2)
      }
    }
  }

  private var currentResidenceField: some View {
    VStack(alignment: .leading, spacing: 4) {
      HStack(spacing: 10) {
        Button { activeSheet = .currentResidence } label: {
          HStack(spacing: 12) {
            Text("现居地")
              .font(.system(size: 15, weight: .medium))
              .foregroundColor(MagicFaceTheme.textSecondary)
              .frame(width: 88, alignment: .leading)

            Text(profile.currentResidence.isEmpty ? "选择现居地" : profile.currentResidence)
              .font(.system(size: 16))
              .foregroundColor(
                profile.currentResidence.isEmpty ? MagicFaceTheme.textCaption : MagicFaceTheme.textPrimary
              )
              .frame(maxWidth: .infinity, alignment: .trailing)
              .lineLimit(2)
              .multilineTextAlignment(.trailing)

            Image(systemName: "chevron.right")
              .font(.system(size: 13, weight: .semibold))
              .foregroundColor(MagicFaceTheme.purpleSoft)
          }
          .padding(.vertical, 14)
        }
        .buttonStyle(.plain)

        Button {
          Task { await locateCurrentResidence(closeSheet: false) }
        } label: {
          Group {
            if locationService.isLocating {
              ProgressView()
                .tint(MagicFaceTheme.purple)
            } else {
              Image(systemName: "location.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(MagicFaceTheme.purple)
            }
          }
          .frame(width: 44, height: 44)
          .background(MagicFaceTheme.lavenderBg.opacity(0.9))
          .clipShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(locationService.isLocating)
        .accessibilityLabel("使用当前定位填充现居地")
      }

      Divider()
        .overlay(MagicFaceTheme.border.opacity(0.65))

      if let residenceLocateError {
        Text(residenceLocateError)
          .font(.system(size: 12))
          .foregroundColor(Color(red: 0.75, green: 0.22, blue: 0.17))
          .padding(.leading, 2)
      }

      Text("可手动选择，或点右侧定位自动填充")
        .font(.system(size: 12))
        .foregroundColor(MagicFaceTheme.textCaption)
        .padding(.leading, 2)
        .padding(.bottom, 4)
    }
  }

  @ViewBuilder
  private func locateResidenceButton(closeSheetOnSuccess: Bool) -> some View {
    Button {
      Task { await locateCurrentResidence(closeSheet: closeSheetOnSuccess) }
    } label: {
      HStack(spacing: 8) {
        if locationService.isLocating {
          ProgressView()
            .tint(MagicFaceTheme.purple)
        } else {
          Image(systemName: "location.fill")
        }
        Text(locationService.isLocating ? "正在定位…" : "使用当前定位")
          .font(.system(size: 15, weight: .medium))
      }
      .foregroundColor(MagicFaceTheme.purple)
      .frame(maxWidth: .infinity)
      .padding(.vertical, 10)
      .background(MagicFaceTheme.lavenderBg.opacity(0.65))
      .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
    .buttonStyle(.plain)
    .disabled(locationService.isLocating)
    .padding(.horizontal, 16)
    .padding(.top, 4)
  }

  private func locateCurrentResidence(closeSheet: Bool) async {
    residenceLocateError = nil
    do {
      let region = try await locationService.requestCurrentRegion()
      draftResidenceRegion = region
      profile.currentResidence = region.storageText
      if closeSheet { activeSheet = nil }
    } catch {
      residenceLocateError = error.localizedDescription
    }
  }

  private var actionSection: some View {
    VStack(spacing: 16) {
      Button(action: submit) {
        Text(mode == .edit ? "保存" : "完成注册")
          .font(.system(size: 17, weight: .medium))
          .foregroundColor(.white)
          .frame(maxWidth: .infinity)
          .frame(height: 50)
          .background(MagicFaceTheme.primaryButtonGradient)
          .cornerRadius(14)
          .shadow(color: MagicFaceTheme.purpleDeep.opacity(0.12), radius: 6, y: 4)
      }

      if mode == .registration {
        HStack(spacing: 0) {
          Text("注册即表示同意 ")
            .foregroundColor(MagicFaceTheme.textCaption)
          Button("《用户协议》") { activePolicyDocument = .userAgreement }
            .fontWeight(.medium)
            .foregroundColor(MagicFaceTheme.purple)
          Text(" 和 ")
            .foregroundColor(MagicFaceTheme.textCaption)
          Button("《隐私政策》") { activePolicyDocument = .privacyPolicy }
            .fontWeight(.medium)
            .foregroundColor(MagicFaceTheme.purple)
        }
        .font(.system(size: 12))
        .frame(maxWidth: .infinity)
      }
    }
  }

  @ViewBuilder
  private func sheetContent(for sheet: ProfileSheet) -> some View {
    VStack(spacing: 0) {
      pickerSheetHeader(title: sheetTitle(for: sheet)) {
        applySheetSelection(for: sheet)
        activeSheet = nil
      }

      switch sheet {
      case .gender:
        Picker("性别", selection: $draftGender) {
          ForEach(MagicFaceUserProfile.Gender.allCases) { item in
            Text(item.rawValue).tag(item)
          }
        }
        .pickerStyle(.wheel)
        .labelsHidden()
      case .birthDate:
        DatePicker(
          "出生日期",
          selection: $draftBirthDate,
          displayedComponents: .date
        )
        .datePickerStyle(.wheel)
        .labelsHidden()
        .environment(\.locale, Self.chineseLocale)
      case .birthTime:
        VStack(spacing: 8) {
          DatePicker(
            "出生时间",
            selection: $draftBirthTime,
            displayedComponents: .hourAndMinute
          )
          .datePickerStyle(.wheel)
          .labelsHidden()
          .environment(\.locale, Self.chineseLocale)

          Button {
            profile.markBirthTimeUnknown()
            activeSheet = nil
          } label: {
            Text("不清楚具体时间")
              .font(.system(size: 15, weight: .medium))
              .foregroundColor(MagicFaceTheme.purple)
              .frame(maxWidth: .infinity)
              .padding(.vertical, 10)
          }
          .buttonStyle(.plain)
        }
        .padding(.bottom, 8)
      case .birthplace:
        MagicFaceRegionPickerView(selection: $draftBirthplaceRegion)
          .padding(.horizontal, 4)
      case .timezone:
        Picker("出生地时区", selection: $draftTimezone) {
          ForEach(MagicFaceUserProfile.timezoneOptions, id: \.self) { tz in
            Text(tz).tag(tz)
          }
        }
        .pickerStyle(.wheel)
        .labelsHidden()
      case .currentResidence:
        VStack(spacing: 8) {
          locateResidenceButton(closeSheetOnSuccess: true)
          MagicFaceRegionPickerView(selection: $draftResidenceRegion)
            .padding(.horizontal, 4)
        }
        .padding(.bottom, 8)
      case .bloodType:
        Picker("血型", selection: $draftBloodType) {
          ForEach(MagicFaceBloodType.allCases) { type in
            Text(type.displayName).tag(type)
          }
        }
        .pickerStyle(.wheel)
        .labelsHidden()
      case .mbti:
        Picker("人格类型", selection: $draftMbti) {
          ForEach(MagicFaceUserProfile.mbtiOptions, id: \.self) { type in
            Text(type).tag(type)
          }
        }
        .pickerStyle(.wheel)
        .labelsHidden()
      }
    }
  }

  private func pickerSheetHeader(title: String, onDone: @escaping () -> Void) -> some View {
    HStack {
      Button("取消") { activeSheet = nil }
        .foregroundColor(MagicFaceTheme.textSecondary)
      Spacer()
      Text(title)
        .font(.system(size: 16, weight: .semibold))
        .foregroundColor(MagicFaceTheme.textPrimary)
      Spacer()
      Button("完成", action: onDone)
        .font(.system(size: 16, weight: .semibold))
        .foregroundColor(MagicFaceTheme.purple)
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 14)
  }

  private func sheetTitle(for sheet: ProfileSheet) -> String {
    switch sheet {
    case .gender: return "选择性别"
    case .birthDate: return "出生日期"
    case .birthTime: return "出生时间"
    case .birthplace: return "出生地"
    case .timezone: return "出生地时区"
    case .currentResidence: return "现居地"
    case .bloodType: return "选择血型"
    case .mbti: return "人格类型"
    }
  }

  private func sheetHeight(for sheet: ProfileSheet) -> CGFloat {
    switch sheet {
    case .birthTime: return 340
    case .birthplace: return 360
    case .currentResidence: return 420
    default: return 300
    }
  }

  private func syncDrafts(for sheet: ProfileSheet?) {
    guard let sheet else { return }
    switch sheet {
    case .gender:
      draftGender = profile.gender ?? .male
    case .birthDate:
      draftBirthDate = profile.birthDate
    case .birthTime:
      draftBirthTime = profile.birthTime
    case .birthplace:
      draftBirthplaceRegion = profile.birthplace.isEmpty
        ? .default
        : MagicFaceRegionSelection.from(stored: profile.birthplace)
    case .timezone:
      draftTimezone = profile.birthplaceTimezone
    case .currentResidence:
      draftResidenceRegion = profile.currentResidence.isEmpty
        ? .default
        : MagicFaceRegionSelection.from(stored: profile.currentResidence)
    case .bloodType:
      draftBloodType = profile.bloodType ?? .a
    case .mbti:
      draftMbti = profile.mbti ?? MagicFaceUserProfile.mbtiOptions[0]
    }
  }

  private func applySheetSelection(for sheet: ProfileSheet) {
    switch sheet {
    case .gender:
      profile.gender = draftGender
    case .birthDate:
      profile.birthDate = draftBirthDate
    case .birthTime:
      profile.birthTime = draftBirthTime
      profile.birthTimeKnown = true
    case .birthplace:
      profile.birthplace = draftBirthplaceRegion.storageText
      profile.birthplaceTimezone = MagicFaceRegionCatalog.suggestedTimezone(for: draftBirthplaceRegion)
    case .timezone:
      profile.birthplaceTimezone = draftTimezone
    case .currentResidence:
      profile.currentResidence = draftResidenceRegion.storageText
    case .bloodType:
      profile.bloodType = draftBloodType
    case .mbti:
      profile.mbti = draftMbti
    }
  }

  private func profileTextField(
    label: String,
    placeholder: String,
    text: Binding<String>,
    iconStyle: ProfileFieldIconStyle
  ) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(label)
        .font(.system(size: 13, weight: .medium))
        .foregroundColor(MagicFaceTheme.textSecondary)

      HStack(spacing: 10) {
        ProfileFieldIcon(style: iconStyle)
        TextField(placeholder, text: text)
          .font(.system(size: 17))
          .foregroundColor(MagicFaceTheme.textPrimary)
      }
      .padding(.leading, 8)
      .padding(.trailing, 12)
      .frame(height: 48)
      .background(MagicFaceTheme.surfaceGlass)
      .overlay(
        RoundedRectangle(cornerRadius: 12, style: .continuous)
          .stroke(MagicFaceTheme.border.opacity(0.8), lineWidth: 1)
      )
      .cornerRadius(12)
    }
  }

  private func profilePickerField(
    label: String,
    value: String,
    isPlaceholder: Bool,
    showsDivider: Bool = true,
    action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      VStack(spacing: 0) {
        HStack(spacing: 12) {
          Text(label)
            .font(.system(size: 15, weight: .medium))
            .foregroundColor(MagicFaceTheme.textSecondary)
            .frame(width: 88, alignment: .leading)

          Text(value)
            .font(.system(size: 16))
            .foregroundColor(isPlaceholder ? MagicFaceTheme.textCaption : MagicFaceTheme.textPrimary)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .lineLimit(1)

          Image(systemName: "chevron.right")
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(MagicFaceTheme.purpleSoft)
        }
        .padding(.vertical, 14)

        if showsDivider {
          Divider()
            .overlay(MagicFaceTheme.border.opacity(0.65))
        }
      }
    }
    .buttonStyle(.plain)
  }

  private func submit() {
    let trimmed = profile.nickname.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else {
      errorMessage = "请输入昵称"
      return
    }
    guard profile.gender != nil else {
      errorMessage = "请选择性别"
      return
    }

    profile.nickname = trimmed
    errorMessage = nil
    MagicFaceUserProfileStore.save(profile)
    onComplete(profile)
  }

  private static let chineseLocale = Locale(identifier: "zh-Hans_CN")

  private static let dateFormatter: DateFormatter = {
    let f = DateFormatter()
    f.locale = chineseLocale
    f.dateFormat = "yyyy年M月d日"
    return f
  }()

  private static let timeFormatter: DateFormatter = {
    let f = DateFormatter()
    f.locale = chineseLocale
    f.dateFormat = "HH:mm"
    return f
  }()

}

// MARK: - Background

struct MagicFaceProfileBackground: View {
  var body: some View {
    MagicFaceAmbientOrbs()
  }
}

// MARK: - Field Icon

enum ProfileFieldIconStyle {
  case person, calendar, clock
}

struct ProfileFieldIcon: View {
  let style: ProfileFieldIconStyle

  var body: some View {
    RoundedRectangle(cornerRadius: 3, style: .continuous)
      .fill(
        LinearGradient(
          colors: gradientColors,
          startPoint: .top,
          endPoint: .bottom
        )
      )
      .frame(width: 4, height: 32)
  }

  private var gradientColors: [Color] {
    switch style {
    case .person:
      return [
        Color(red: 0.99, green: 0.75, blue: 0.88),
        Color(red: 0.87, green: 0.71, blue: 1.0),
      ]
    case .calendar:
      return [
        Color(red: 0.75, green: 0.88, blue: 1.0),
        Color(red: 0.87, green: 0.71, blue: 1.0),
      ]
    case .clock:
      return [
        Color(red: 1.0, green: 0.85, blue: 0.75),
        Color(red: 0.99, green: 0.75, blue: 0.88),
      ]
    }
  }
}

private enum ProfileSheet: Identifiable {
  case gender, birthDate, birthTime, birthplace, timezone, currentResidence, bloodType, mbti

  var id: String {
    switch self {
    case .gender: return "gender"
    case .birthDate: return "birthDate"
    case .birthTime: return "birthTime"
    case .birthplace: return "birthplace"
    case .timezone: return "timezone"
    case .currentResidence: return "currentResidence"
    case .bloodType: return "bloodType"
    case .mbti: return "mbti"
    }
  }
}

private extension View {
  @ViewBuilder
  func applyProfilePickerSheetBackground() -> some View {
    if #available(iOS 16.4, *) {
      self.presentationBackground(.ultraThinMaterial)
    } else {
      self.background(.ultraThinMaterial)
    }
  }
}
