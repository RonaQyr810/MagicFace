import Foundation

/// 本地持久化的双人匹配记录。
struct MagicFaceMatchHistoryRecord: Identifiable, Codable {
  let id: String
  let createdAt: Date
  let overallScore: Double
  let archetype: String
  let chemistrySummary: String
  let response: MagicFaceAPIClient.MatchResponse

  init(from response: MagicFaceAPIClient.MatchResponse, createdAt: Date = Date()) {
    id = response.id ?? UUID().uuidString
    self.createdAt = createdAt
    overallScore = response.result.overallScore
    archetype = response.result.archetype
    chemistrySummary = response.result.report.chemistry
    self.response = response
  }

  var archetypeLabel: String {
    MagicFaceMatchLabels.archetype(archetype)
  }
}

enum MagicFaceMatchLabels {
  static func archetype(_ key: String) -> String {
    switch key {
    case "powerDuel": return "强强博弈型"
    case "yinYang": return "阴阳咬合型"
    case "kiteLine": return "风筝与线型"
    case "twinFlame": return "双生火焰型"
    default: return key
    }
  }
}

enum MagicFaceMatchHistoryStore {
  private static let storageKey = "magicface.matchHistory"
  private static let maxRecords = 50

  static func loadAll() -> [MagicFaceMatchHistoryRecord] {
    guard let data = UserDefaults.standard.data(forKey: storageKey),
          let records = try? JSONDecoder().decode([MagicFaceMatchHistoryRecord].self, from: data)
    else { return [] }
    return records.sorted { $0.createdAt > $1.createdAt }
  }

  @discardableResult
  static func append(_ response: MagicFaceAPIClient.MatchResponse) -> MagicFaceMatchHistoryRecord {
    var records = loadAll()
    let record = MagicFaceMatchHistoryRecord(from: response)
    records.removeAll { $0.id == record.id }
    records.insert(record, at: 0)
    if records.count > maxRecords {
      records = Array(records.prefix(maxRecords))
    }
    save(records)
    return record
  }

  static func delete(id: String) {
    var records = loadAll()
    records.removeAll { $0.id == id }
    save(records)
  }

  private static func save(_ records: [MagicFaceMatchHistoryRecord]) {
    if let data = try? JSONEncoder().encode(records) {
      UserDefaults.standard.set(data, forKey: storageKey)
    }
  }
}
