import Foundation
import UIKit

/// 立相 API 地址配置 — 云端认证复用 Documents/ios `APIConfig`，算法走本地 FastAPI。
public enum MagicFaceAPIConfig {
  private static let defaultAlgoPort = 8788

  /// 立相算法 FastAPI（面相标注、八字、匹配等）
  public static var algoBaseURL: String {
    if let env = ProcessInfo.processInfo.environment["MAGICFACE_API"] {
      let trimmed = env.trimmingCharacters(in: .whitespacesAndNewlines)
        .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
      if !trimmed.isEmpty { return trimmed }
    }
    if let bundled = infoPlistString(key: "AlgoAPIBaseURL"), !bundled.isEmpty {
      return bundled.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }
    return developmentAlgoBaseURL
  }

  /// Debug 真机优先读 Info.plist 注入的局域网 / Bonjour 主机（与 face3dapp 构建脚本一致）。
  private static var developmentAlgoBaseURL: String {
    let port = algoAPIPort
    #if targetEnvironment(simulator)
    return "http://127.0.0.1:\(port)"
    #else
    let host = resolveDevelopmentHost() ?? "127.0.0.1"
    return "http://\(host):\(port)"
    #endif
  }

  private static var algoAPIPort: Int {
    if let raw = infoPlistString(key: "AlgoAPIPort"), let port = Int(raw), port > 0 {
      return port
    }
    return defaultAlgoPort
  }

  private static func infoPlistString(key: String) -> String? {
    guard let raw = Bundle.main.object(forInfoDictionaryKey: key) as? String else { return nil }
    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    return trimmed.isEmpty ? nil : trimmed
  }

  private static func resolveDevelopmentHost() -> String? {
    if let bonjour = infoPlistString(key: "DevBonjourHost"),
       bonjour != "localhost.local" {
      return bonjour
    }
    if let ip = infoPlistString(key: "DevLANHost"),
       ip != "127.0.0.1",
       !ip.hasPrefix("169.254.") {
      return ip
    }
    if let bonjour = infoPlistString(key: "DevBonjourHost") {
      return bonjour
    }
    return infoPlistString(key: "DevLANHost")
  }

  /// 供设置页或错误提示展示当前算法 API 地址。
  public static var algoEndpointDescription: String {
    algoBaseURL
  }

  #if !MAGICFACE_DEMO_AUTH
  /// 颜知城 `/api/v1` 根地址（短信登录、用户资料、文件等）
  public static var yanzhichengAPIRoot: URL {
    APIConfig.apiRootURL
  }

  public static var yanzhichengEndpointDescription: String {
    APIConfig.apiEndpointDescription
  }
  #endif
}

/// 立相 API 客户端 — 对接 packages/api。
public final class MagicFaceAPIClient {
  public let baseURL: String

  public init(baseURL: String) {
    self.baseURL = baseURL.hasSuffix("/") ? String(baseURL.dropLast()) : baseURL
  }

  // MARK: - Models

  public struct ProfileResponse: Codable {
    public let id: String
    public let profile: [String: MagicFaceAnyCodable]?
  }

  public struct CompatibilityReportDTO: Codable {
    public let chemistry: String
    public let energyFlow: String
    public let goldenMoments: String
    public let stormMoments: String
    public let advice: String
  }

  public struct CompatibilityResultDTO: Codable {
    public let overallScore: Double
    public let complementScore: Double
    public let resonanceScore: Double
    public let anchorScore: Double
    public let archetype: String
    public let report: CompatibilityReportDTO
  }

  public struct MatchResponse: Codable {
    public let id: String?
    public let profileAId: String?
    public let profileBId: String?
    public let result: CompatibilityResultDTO
  }

  public struct InviteResponse: Codable {
    public let inviteId: String
    public let inviteCode: String
    public let hostProfileId: String
    public let status: String
    public let inviteUrl: String?
    public let expiresAt: String?
  }

  public struct ArchetypeRecommendation: Codable {
    public let id: String
    public let name: String
    public let category: String
    public let description: String?
    public let matchScore: Double?
  }

  public struct ArchetypeMatchResponse: Codable {
    public let profileId: String
    public let recommendations: [ArchetypeRecommendation]
  }

  public struct TraitDTO: Codable {
    public let id: Int
    public let name: String
  }

  public struct PoeticFeatureDTO: Codable {
    public let key: String
    public let name: String
    public let category: String
    public let personality: String
    public let matchWith: [String]
    public let matchReason: String
  }

  public struct MatchSuggestionDTO: Codable {
    public let type: String
    public let selfFeature: String?
    public let partnerFeature: String?
    public let title: String
    public let reason: String
    public let score: Double?
  }

  public struct AnnotationPointDTO: Codable {
    public let x: Double
    public let y: Double
    public let index: Int?
  }

  public struct AnnotationRegionDTO: Codable {
    public let id: String
    public let label: String
    public let color: String
    public let draw: String?
    public let points: [AnnotationPointDTO]
    public let centroid: AnnotationPointDTO?
  }

  public struct AnnotationsDTO: Codable {
    public let front: [AnnotationRegionDTO]?
    public let profile: [AnnotationRegionDTO]?
  }

  public struct SingleAnalysisResponse: Codable {
    public let profileId: String?
    public let faceShapeName: String
    public let personalitySummary: String
    public let traits: [TraitDTO]
    public let poeticFeatures: [PoeticFeatureDTO]?
    public let matchSuggestions: [MatchSuggestionDTO]?
    public let courtRatios: [Double]
    public let eyeSegmentRatios: [Double]
  }

  public struct BaziPillarDTO: Codable {
    public let ganZhi: String
    public let gan: String
    public let zhi: String
    public let ganWuxing: String?
    public let zhiWuxing: String?
    public let naYin: String?
    public let shiShenGan: String?
    public let shiShenZhi: [String]?
  }

  public struct WuxingAnalysisDTO: Codable {
    public let scores: [String: Double]
    public let countsText: String
    public let missing: [String]
    public let strongest: String
    public let weakest: String
    public let balance: String
    public let balanceLevel: String
    public let shengRelations: [String]
    public let keRelations: [String]
    public let summary: String
  }

  public struct ShiShenPillarDTO: Codable {
    public let label: String
    public let gan: String
    public let zhi: [String]
  }

  public struct ShiShenDTO: Codable {
    public let byPillar: [String: ShiShenPillarDTO]
    public let counts: [String: Int]
    public let present: [String]
    public let missing: [String]
    public let summary: String
  }

  public struct ShenShaItemDTO: Codable, Identifiable {
    public var id: String { name + (pillars.joined()) }
    public let name: String
    public let pillars: [String]
    public let type: String
    public let note: String
  }

  public struct ShenShaDTO: Codable {
    public let items: [ShenShaItemDTO]
    public let auspicious: [String]
    public let inauspicious: [String]
    public let neutral: [String]
    public let summary: String
  }

  public struct XiYongShenDTO: Codable {
    public let strength: String
    public let favorable: [String]
    public let unfavorable: [String]
    public let reason: String
  }

  public struct DaYunDTO: Codable {
    public let ganZhi: String
    public let startAge: Int
    public let endAge: Int
    public let startYear: Int
    public let endYear: Int
    public let isCurrent: Bool?
  }

  public struct LiuNianDTO: Codable {
    public let year: Int
    public let ganZhi: String
    public let age: Int
    public let isCurrent: Bool?
  }

  public struct YunStartDTO: Codable {
    public let year: Int?
    public let month: Int?
    public let day: Int?
    public let age: Int?
    public let forward: Bool?
    public let description: String?
    public let solarDate: String?
  }

  public struct BaziResponse: Codable {
    public let display: String
    public let lunarDate: String
    public let dayMaster: String
    public let dayMasterWuxing: String
    public let summary: String
    public let deepSummary: String?
    public let pillars: [String: BaziPillarDTO]
    public let xiYongShen: XiYongShenDTO?
    public let yunStart: YunStartDTO?
    public let daYun: [DaYunDTO]?
    public let currentDaYun: DaYunDTO?
    public let liuNian: [LiuNianDTO]?
    public let currentLiuNian: LiuNianDTO?
    public let wuxingAnalysis: WuxingAnalysisDTO?
    public let shiShen: ShiShenDTO?
    public let shenSha: ShenShaDTO?

    enum CodingKeys: String, CodingKey {
      case display, lunarDate, dayMaster, dayMasterWuxing, summary, deepSummary
      case pillars, xiYongShen, yunStart, daYun, currentDaYun, liuNian, currentLiuNian
      case wuxingAnalysis, shiShen, shenSha
    }

    public init(from decoder: Decoder) throws {
      let c = try decoder.container(keyedBy: CodingKeys.self)
      display = try c.decode(String.self, forKey: .display)
      lunarDate = try c.decode(String.self, forKey: .lunarDate)
      dayMaster = try c.decode(String.self, forKey: .dayMaster)
      dayMasterWuxing = try c.decode(String.self, forKey: .dayMasterWuxing)
      summary = try c.decode(String.self, forKey: .summary)
      deepSummary = try c.decodeIfPresent(String.self, forKey: .deepSummary)
      pillars = try c.decode([String: BaziPillarDTO].self, forKey: .pillars)
      xiYongShen = try c.decodeIfPresent(XiYongShenDTO.self, forKey: .xiYongShen)
      yunStart = try c.decodeIfPresent(YunStartDTO.self, forKey: .yunStart)
      daYun = try c.decodeIfPresent([DaYunDTO].self, forKey: .daYun)
      currentDaYun = try c.decodeIfPresent(DaYunDTO.self, forKey: .currentDaYun)
      liuNian = try c.decodeIfPresent([LiuNianDTO].self, forKey: .liuNian)
      currentLiuNian = try c.decodeIfPresent(LiuNianDTO.self, forKey: .currentLiuNian)
      wuxingAnalysis = try c.decodeIfPresent(WuxingAnalysisDTO.self, forKey: .wuxingAnalysis)
      shiShen = try c.decodeIfPresent(ShiShenDTO.self, forKey: .shiShen)
      shenSha = try c.decodeIfPresent(ShenShaDTO.self, forKey: .shenSha)
    }
  }

  public struct VisualAnalysisResponse: Codable {
    public let profileId: String?
    public let pose: String?
    public let imageBase64: String?
    public let faceShapeName: String
    public let personalitySummary: String
    public let traits: [TraitDTO]
    public let poeticFeatures: [PoeticFeatureDTO]?
    public let matchSuggestions: [MatchSuggestionDTO]?
    public let annotations: AnnotationsDTO?
  }

  // MARK: - API

  public func createProfile(userId: String, image: UIImage) async throws -> ProfileResponse {
    guard let jpeg = image.jpegData(compressionQuality: 0.88) else {
      throw MagicFaceAPIError.invalidImage
    }
    let boundary = UUID().uuidString
    var body = Data()
    body.append("--\(boundary)\r\n")
    body.append("Content-Disposition: form-data; name=\"userId\"\r\n\r\n")
    body.append("\(userId)\r\n")
    body.append("--\(boundary)\r\n")
    body.append("Content-Disposition: form-data; name=\"source\"\r\n\r\n")
    body.append("photo\r\n")
    body.append("--\(boundary)\r\n")
    body.append("Content-Disposition: form-data; name=\"image\"; filename=\"face.jpg\"\r\n")
    body.append("Content-Type: image/jpeg\r\n\r\n")
    body.append(jpeg)
    body.append("\r\n--\(boundary)--\r\n")

    var request = URLRequest(url: URL(string: "\(baseURL)/profiles")!)
    request.httpMethod = "POST"
    request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
    request.httpBody = body
    return try await decode(request, as: ProfileResponse.self)
  }

  public func createProfileFromLandmarks(
    userId: String,
    landmarks: [[Double]],
    imageWidth: Double,
    imageHeight: Double
  ) async throws -> ProfileResponse {
    struct Body: Encodable {
      let userId: String
      let landmarks: [[Double]]
      let imageWidth: Double
      let imageHeight: Double
      let source: String
    }
    var request = URLRequest(url: URL(string: "\(baseURL)/profiles/from-landmarks")!)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.httpBody = try JSONEncoder().encode(
      Body(userId: userId, landmarks: landmarks, imageWidth: imageWidth, imageHeight: imageHeight, source: "photo"))
    return try await decode(request, as: ProfileResponse.self)
  }

  public func matchProfiles(profileAId: String, profileBId: String) async throws -> MatchResponse {
    struct Body: Encodable {
      let profileAId: String
      let profileBId: String
    }
    var request = URLRequest(url: URL(string: "\(baseURL)/compatibility/match")!)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.httpBody = try JSONEncoder().encode(Body(profileAId: profileAId, profileBId: profileBId))
    return try await decode(request, as: MatchResponse.self)
  }

  public func createInvite(hostProfileId: String, ttlHours: Int = 72) async throws -> InviteResponse {
    struct Body: Encodable {
      let hostProfileId: String
      let ttlHours: Int
    }
    var request = URLRequest(url: URL(string: "\(baseURL)/invites")!)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.httpBody = try JSONEncoder().encode(Body(hostProfileId: hostProfileId, ttlHours: ttlHours))
    return try await decode(request, as: InviteResponse.self)
  }

  public func matchArchetypes(profileId: String, topN: Int = 5) async throws -> ArchetypeMatchResponse {
    struct Body: Encodable {
      let profileId: String
      let topN: Int
    }
    var request = URLRequest(url: URL(string: "\(baseURL)/archetypes/match")!)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.httpBody = try JSONEncoder().encode(Body(profileId: profileId, topN: topN))
    return try await decode(request, as: ArchetypeMatchResponse.self)
  }

  public func visualAnalysis(userId: String, image: UIImage, pose: String = "front") async throws -> VisualAnalysisResponse {
    guard let jpeg = image.jpegData(compressionQuality: 0.88) else {
      throw MagicFaceAPIError.invalidImage
    }
    let boundary = UUID().uuidString
    var body = Data()
    body.append("--\(boundary)\r\n")
    body.append("Content-Disposition: form-data; name=\"userId\"\r\n\r\n")
    body.append("\(userId)\r\n")
    body.append("--\(boundary)\r\n")
    body.append("Content-Disposition: form-data; name=\"pose\"\r\n\r\n")
    body.append("\(pose)\r\n")
    body.append("--\(boundary)\r\n")
    body.append("Content-Disposition: form-data; name=\"image\"; filename=\"face.jpg\"\r\n")
    body.append("Content-Type: image/jpeg\r\n\r\n")
    body.append(jpeg)
    body.append("\r\n--\(boundary)--\r\n")

    var request = URLRequest(url: URL(string: "\(baseURL)/analysis/visual")!)
    request.httpMethod = "POST"
    request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
    request.httpBody = body
    return try await decode(request, as: VisualAnalysisResponse.self)
  }

  public func singleAnalysis(profileId: String) async throws -> SingleAnalysisResponse {
    struct Body: Encodable {
      let profileId: String
    }
    var request = URLRequest(url: URL(string: "\(baseURL)/analysis/single")!)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.httpBody = try JSONEncoder().encode(Body(profileId: profileId))
    return try await decode(request, as: SingleAnalysisResponse.self)
  }

  public func fetchBazi(
    birthDate: String,
    birthTime: String,
    gender: String? = nil
  ) async throws -> BaziResponse {
    struct Body: Encodable {
      let birthDate: String
      let birthTime: String
      let gender: String?
    }
    var request = URLRequest(url: URL(string: "\(baseURL)/astro/bazi")!)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.httpBody = try JSONEncoder().encode(
      Body(birthDate: birthDate, birthTime: birthTime, gender: gender))
    return try await decode(request, as: BaziResponse.self)
  }

  private func decode<T: Decodable>(_ request: URLRequest, as type: T.Type) async throws -> T {
    let (data, response) = try await URLSession.shared.data(for: request)
    guard let http = response as? HTTPURLResponse else { throw MagicFaceAPIError.network }
    guard (200...299).contains(http.statusCode) else {
      let msg = String(data: data, encoding: .utf8) ?? "HTTP \(http.statusCode)"
      throw MagicFaceAPIError.server(msg)
    }
    return try JSONDecoder().decode(T.self, from: data)
  }
}

public enum MagicFaceAPIError: LocalizedError {
  case invalidImage, network, server(String)
  public var errorDescription: String? {
    switch self {
    case .invalidImage: return "无法读取图片"
    case .network: return "网络错误"
    case .server(let m): return m
    }
  }
}

/// Minimal AnyCodable for profile dict decoding.
public struct MagicFaceAnyCodable: Codable {
  public init(from decoder: Decoder) throws {
    let container = try decoder.singleValueContainer()
    if let v = try? container.decode(String.self) { value = v }
    else if let v = try? container.decode(Double.self) { value = v }
    else if let v = try? container.decode(Bool.self) { value = v }
    else { value = nil }
  }
  public let value: Any?
  public func encode(to encoder: Encoder) throws {}
}

private extension Data {
  mutating func append(_ string: String) {
    if let d = string.data(using: .utf8) { append(d) }
  }
}
