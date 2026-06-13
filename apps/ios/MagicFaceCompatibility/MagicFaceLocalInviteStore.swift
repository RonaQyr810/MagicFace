import Foundation

/// 无后端时在本地生成并持久化邀请码（供演示；对方完成匹配仍需 API 或同机流程）。
enum MagicFaceLocalInviteStore {
  struct Record: Codable {
    let inviteId: String
    let inviteCode: String
    let hostProfileId: String
    let hostProfile: MagicFaceCompatibilityEngine.FaceProfile
    let status: String
    let createdAt: Date
    let expiresAt: Date
  }

  private static let storageKey = "magicface.localInvites"

  static func create(
    hostProfileId: String,
    hostProfile: MagicFaceCompatibilityEngine.FaceProfile,
    ttlHours: Int = 72
  ) -> MagicFaceAPIClient.InviteResponse {
    let inviteId = UUID().uuidString
    let code = String(UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(8)).uppercased()
    let now = Date()
    let expires = now.addingTimeInterval(TimeInterval(ttlHours * 3600))
    let record = Record(
      inviteId: inviteId,
      inviteCode: code,
      hostProfileId: hostProfileId,
      hostProfile: hostProfile,
      status: "pending",
      createdAt: now,
      expiresAt: expires
    )
    var all = loadAll()
    all[inviteId] = record
    saveAll(all)
    return toResponse(record)
  }

  static func lookup(code: String) -> Record? {
    loadAll().values.first { $0.inviteCode.uppercased() == code.uppercased() }
  }

  private static func toResponse(_ record: Record) -> MagicFaceAPIClient.InviteResponse {
    MagicFaceAPIClient.InviteResponse(
      inviteId: record.inviteId,
      inviteCode: record.inviteCode,
      hostProfileId: record.hostProfileId,
      status: record.status,
      inviteUrl: "/invite/\(record.inviteCode)",
      expiresAt: ISO8601DateFormatter().string(from: record.expiresAt)
    )
  }

  private static func loadAll() -> [String: Record] {
    guard let data = UserDefaults.standard.data(forKey: storageKey),
          let decoded = try? JSONDecoder().decode([String: Record].self, from: data)
    else { return [:] }
    return decoded
  }

  private static func saveAll(_ records: [String: Record]) {
    guard let data = try? JSONEncoder().encode(records) else { return }
    UserDefaults.standard.set(data, forKey: storageKey)
  }
}
