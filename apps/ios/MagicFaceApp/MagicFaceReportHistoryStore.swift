import Foundation

/// 本地持久化的单人面相报告记录。
struct MagicFaceReportRecord: Identifiable, Codable {
  struct TraitItem: Identifiable, Codable, Equatable {
    let id: Int
    let name: String
  }

  let id: String
  let createdAt: Date
  let faceShape: String
  let realmSummary: String
  let layoutSummary: String
  let personalitySummary: String
  let traitItems: [TraitItem]
  let personalProfile: MagicFacePersonalProfileSnapshot?

  init(from report: MagicFaceSingleFaceReport, createdAt: Date = Date()) {
    id = report.profileId ?? UUID().uuidString
    self.createdAt = createdAt
    faceShape = report.faceShape
    realmSummary = report.realmSummary
    layoutSummary = report.layoutSummary
    personalitySummary = report.personalitySummary
    traitItems = report.traitItems.map { TraitItem(id: $0.id, name: $0.name) }
    personalProfile = report.personalProfile
  }

  func toReport() -> MagicFaceSingleFaceReport {
    MagicFaceSingleFaceReport(
      profileId: id,
      faceShape: faceShape,
      realmSummary: realmSummary,
      layoutSummary: layoutSummary,
      personalitySummary: personalitySummary,
      activeTraits: traitItems.map(\.name),
      traitItems: traitItems.map { MagicFaceSingleFaceReport.TraitItem(id: $0.id, name: $0.name) },
      poeticFeatures: [],
      matchSuggestions: [],
      frontImage: nil,
      sideImage: nil,
      frontAnnotations: [],
      sideAnnotations: [],
      personalProfile: personalProfile
    )
  }
}

enum MagicFaceReportHistoryStore {
  private static let storageKey = "magicface.faceReportHistory"
  private static let maxRecords = 50

  static func loadAll() -> [MagicFaceReportRecord] {
    guard let data = UserDefaults.standard.data(forKey: storageKey),
          let records = try? JSONDecoder().decode([MagicFaceReportRecord].self, from: data)
    else { return [] }
    return records.sorted { $0.createdAt > $1.createdAt }
  }

  @discardableResult
  static func append(_ report: MagicFaceSingleFaceReport) -> MagicFaceReportRecord {
    var records = loadAll()
    let record = MagicFaceReportRecord(from: report)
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

  private static func save(_ records: [MagicFaceReportRecord]) {
    if let data = try? JSONEncoder().encode(records) {
      UserDefaults.standard.set(data, forKey: storageKey)
    }
  }
}
