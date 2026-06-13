import SwiftUI

/// 历史双人匹配列表。
struct MagicFaceMatchHistoryView: View {
  var onOpenMatch: (MagicFaceAPIClient.MatchResponse) -> Void
  var onClose: () -> Void

  @State private var records: [MagicFaceMatchHistoryRecord] = []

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
                  onOpenMatch(record.response)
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
      .navigationTitle("匹配历史")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .navigationBarLeading) {
          Button("关闭", action: onClose)
            .foregroundColor(MagicFaceTheme.purple)
        }
      }
      .onAppear { records = MagicFaceMatchHistoryStore.loadAll() }
    }
  }

  private var emptyState: some View {
    VStack(spacing: 16) {
      Image(systemName: "heart.text.square")
        .font(.system(size: 44))
        .foregroundColor(MagicFaceTheme.purpleSoft)
      Text("暂无匹配记录")
        .font(.headline)
        .foregroundColor(MagicFaceTheme.textPrimary)
      Text("在「匹配」Tab 完成一次双人适配分析后，结果会自动保存在这里。")
        .font(.subheadline)
        .foregroundColor(MagicFaceTheme.textMuted)
        .multilineTextAlignment(.center)
        .padding(.horizontal, 32)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
  }

  private func historyRow(_ record: MagicFaceMatchHistoryRecord) -> some View {
    HStack(spacing: 14) {
      ZStack {
        Circle()
          .fill(MagicFaceTheme.lavenderBg)
          .frame(width: 48, height: 48)
        Text(String(format: "%.0f", record.overallScore))
          .font(.headline)
          .foregroundColor(MagicFaceTheme.purple)
      }

      VStack(alignment: .leading, spacing: 4) {
        Text(record.archetypeLabel)
          .font(.headline)
          .foregroundColor(MagicFaceTheme.textPrimary)
        Text(record.chemistrySummary)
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
      MagicFaceMatchHistoryStore.delete(id: records[index].id)
    }
    records = MagicFaceMatchHistoryStore.loadAll()
  }
}
