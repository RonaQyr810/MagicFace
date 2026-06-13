import SwiftUI

/// 历史面相报告列表。
struct MagicFaceReportHistoryView: View {
  var onOpenReport: (MagicFaceSingleFaceReport) -> Void
  var onClose: () -> Void

  @State private var records: [MagicFaceReportRecord] = []

  var body: some View {
    NavigationStack {
      ZStack {
        MagicFacePageBackground()

        Group {
          if records.isEmpty {
            emptyState
          } else {
            List {
              ForEach(records) { record in
                Button {
                  onOpenReport(record.toReport())
                } label: {
                  historyRow(record)
                }
                .buttonStyle(.plain)
              }
              .onDelete(perform: deleteRecords)
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
          }
        }
      }
      .navigationTitle("历史报告")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .navigationBarLeading) {
          Button("关闭", action: onClose)
            .foregroundColor(MagicFaceTheme.purple)
        }
      }
      .onAppear { records = MagicFaceReportHistoryStore.loadAll() }
    }
  }

  private var emptyState: some View {
    VStack(spacing: 16) {
      Image(systemName: "doc.text.magnifyingglass")
        .font(.system(size: 44))
        .foregroundColor(MagicFaceTheme.purpleSoft)
      Text("暂无历史报告")
        .font(.headline)
        .foregroundColor(MagicFaceTheme.textPrimary)
      Text("完成一次面相分析后，报告会自动保存在这里。")
        .font(.subheadline)
        .foregroundColor(MagicFaceTheme.textMuted)
        .multilineTextAlignment(.center)
        .padding(.horizontal, 32)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
  }

  private func historyRow(_ record: MagicFaceReportRecord) -> some View {
    HStack(spacing: 14) {
      ZStack {
        Circle()
          .fill(MagicFaceTheme.lavenderBg)
          .frame(width: 48, height: 48)
        Text(String(record.faceShape.prefix(1)))
          .font(.headline)
          .foregroundColor(MagicFaceTheme.purple)
      }

      VStack(alignment: .leading, spacing: 4) {
        Text(record.faceShape)
          .font(.headline)
          .foregroundColor(MagicFaceTheme.textPrimary)
        Text(record.personalitySummary)
          .font(.caption)
          .foregroundColor(MagicFaceTheme.textSecondary)
          .lineLimit(2)
        Text(formattedDate(record.createdAt))
          .font(.caption2)
          .foregroundColor(MagicFaceTheme.textMuted)
      }

      Spacer(minLength: 0)

      Image(systemName: "chevron.right")
        .font(.caption.weight(.semibold))
        .foregroundColor(MagicFaceTheme.textMuted)
    }
    .padding(.vertical, 4)
  }

  private func formattedDate(_ date: Date) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "zh-Hans_CN")
    f.dateFormat = "yyyy年M月d日 HH:mm"
    return f.string(from: date)
  }

  private func deleteRecords(at offsets: IndexSet) {
    for index in offsets {
      MagicFaceReportHistoryStore.delete(id: records[index].id)
    }
    records = MagicFaceReportHistoryStore.loadAll()
  }
}
