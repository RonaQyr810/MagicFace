import Foundation
import UIKit

/// 用户资料 — 注册完善资料页采集，本地持久化。
public struct MagicFaceUserProfile: Codable, Equatable {
  public enum Gender: String, Codable, CaseIterable, Identifiable {
    case male = "男"
    case female = "女"
    case other = "其他"

    public var id: String { rawValue }
  }

  public var nickname: String
  public var gender: Gender?
  public var birthDate: Date
  public var birthTime: Date
  /// 为 false 时八字排盘使用 `baziDefaultBirthTime`（午时 12:00）。
  public var birthTimeKnown: Bool
  public var birthplace: String
  public var birthplaceTimezone: String
  public var currentResidence: String
  public var mbti: String?
  public var bloodType: MagicFaceBloodType?
  public var avatarJPEGData: Data?

  public init(
    nickname: String = "",
    gender: Gender? = nil,
    birthDate: Date = MagicFaceUserProfile.defaultBirthDate,
    birthTime: Date = MagicFaceUserProfile.defaultBirthTime,
    birthTimeKnown: Bool = false,
    birthplace: String = "",
    birthplaceTimezone: String = "UTC+8 北京时间",
    currentResidence: String = "",
    mbti: String? = nil,
    bloodType: MagicFaceBloodType? = nil,
    avatarJPEGData: Data? = nil
  ) {
    self.nickname = nickname
    self.gender = gender
    self.birthDate = birthDate
    self.birthTime = birthTime
    self.birthTimeKnown = birthTimeKnown
    self.birthplace = birthplace
    self.birthplaceTimezone = birthplaceTimezone
    self.currentResidence = currentResidence
    self.mbti = mbti
    self.bloodType = bloodType
    self.avatarJPEGData = avatarJPEGData
  }

  public static let defaultBirthDate: Date = {
    var c = Calendar.current.dateComponents([.year, .month, .day], from: Date())
    c.year = 2000
    c.month = 1
    c.day = 1
    return Calendar.current.date(from: c) ?? Date()
  }()

  public static let baziDefaultBirthTime = "12:00"

  public static let defaultBirthTime: Date = {
    var c = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: Date())
    c.hour = 12
    c.minute = 0
    return Calendar.current.date(from: c) ?? Date()
  }()

  /// 八字/命理分析排盘用出生时辰；不清楚具体时间时固定为午时 12:00。
  public func baziBirthTimeString(calendar: Calendar = .current) -> String {
    guard birthTimeKnown else { return Self.baziDefaultBirthTime }
    let hour = calendar.component(.hour, from: birthTime)
    let minute = calendar.component(.minute, from: birthTime)
    return String(format: "%02d:%02d", hour, minute)
  }

  public func birthTimeDisplayText(timeFormatter: DateFormatter) -> String {
    birthTimeKnown ? timeFormatter.string(from: birthTime) : "不清楚（按 12:00 排盘）"
  }

  public mutating func markBirthTimeUnknown() {
    birthTimeKnown = false
    birthTime = Self.defaultBirthTime
  }

  private enum CodingKeys: String, CodingKey {
    case nickname, gender, birthDate, birthTime, birthTimeKnown
    case birthplace, birthplaceTimezone, currentResidence, mbti, bloodType, avatarJPEGData
  }

  public init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    nickname = try c.decode(String.self, forKey: .nickname)
    gender = try c.decodeIfPresent(Gender.self, forKey: .gender)
    birthDate = try c.decode(Date.self, forKey: .birthDate)
    birthTime = try c.decode(Date.self, forKey: .birthTime)
    birthTimeKnown = try c.decodeIfPresent(Bool.self, forKey: .birthTimeKnown) ?? false
    birthplace = try c.decode(String.self, forKey: .birthplace)
    birthplaceTimezone = try c.decode(String.self, forKey: .birthplaceTimezone)
    currentResidence = try c.decode(String.self, forKey: .currentResidence)
    mbti = try c.decodeIfPresent(String.self, forKey: .mbti)
    bloodType = try c.decodeIfPresent(MagicFaceBloodType.self, forKey: .bloodType)
    avatarJPEGData = try c.decodeIfPresent(Data.self, forKey: .avatarJPEGData)
  }

  public func encode(to encoder: Encoder) throws {
    var c = encoder.container(keyedBy: CodingKeys.self)
    try c.encode(nickname, forKey: .nickname)
    try c.encodeIfPresent(gender, forKey: .gender)
    try c.encode(birthDate, forKey: .birthDate)
    try c.encode(birthTime, forKey: .birthTime)
    try c.encode(birthTimeKnown, forKey: .birthTimeKnown)
    try c.encode(birthplace, forKey: .birthplace)
    try c.encode(birthplaceTimezone, forKey: .birthplaceTimezone)
    try c.encode(currentResidence, forKey: .currentResidence)
    try c.encodeIfPresent(mbti, forKey: .mbti)
    try c.encodeIfPresent(bloodType, forKey: .bloodType)
    try c.encodeIfPresent(avatarJPEGData, forKey: .avatarJPEGData)
  }

  public static let timezoneOptions = [
    "UTC+8 北京时间",
    "UTC+9 东京时间",
    "UTC+0 格林威治时间",
    "UTC-5 纽约时间",
    "UTC-8 洛杉矶时间",
  ]

  public static let mbtiOptions = [
    "INTJ", "INTP", "ENTJ", "ENTP",
    "INFJ", "INFP", "ENFJ", "ENFP",
    "ISTJ", "ISFJ", "ESTJ", "ESFJ",
    "ISTP", "ISFP", "ESTP", "ESFP",
  ]

  public var avatarImage: UIImage? {
    guard let avatarJPEGData else { return nil }
    return UIImage(data: avatarJPEGData)
  }

  public var isComplete: Bool {
    !nickname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
      && gender != nil
  }
}

public enum MagicFaceUserProfileStore {
  private static let profileKey = "magicface.userProfile"
  private static let completeKey = "magicface.profileComplete"

  public static var isComplete: Bool {
    UserDefaults.standard.bool(forKey: completeKey)
  }

  public static func load() -> MagicFaceUserProfile? {
    guard let data = UserDefaults.standard.data(forKey: profileKey) else { return nil }
    return try? JSONDecoder().decode(MagicFaceUserProfile.self, from: data)
  }

  public static func save(_ profile: MagicFaceUserProfile) {
    if let data = try? JSONEncoder().encode(profile) {
      UserDefaults.standard.set(data, forKey: profileKey)
    }
    UserDefaults.standard.set(profile.isComplete, forKey: completeKey)
  }

  public static func clear() {
    UserDefaults.standard.removeObject(forKey: profileKey)
    UserDefaults.standard.set(false, forKey: completeKey)
  }
}
