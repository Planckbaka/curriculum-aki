import SwiftUI
import SwiftData

/// Data management view for exporting and importing curriculum data.
/// Routes to dedicated sub-views for each operation.
struct DataManagerView: View {
    var body: some View {
        List {
            exportSection
            importSection
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.Colors.background)
        .navigationTitle("数据管理")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Export Section

    private var exportSection: some View {
        Section {
            NavigationLink {
                ExportOptionsView()
            } label: {
                Label("导出学期数据", systemImage: "square.and.arrow.up")
                    .foregroundStyle(AppTheme.Colors.textPrimary)
            }
            .listRowBackground(AppTheme.Colors.surface)
        } header: {
            Text("导出")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
    }

    // MARK: - Import Section

    private var importSection: some View {
        Section {
            NavigationLink {
                ImportPreviewView(importMode: .json)
            } label: {
                Label("从 JSON 文件导入", systemImage: "square.and.arrow.down")
                    .foregroundStyle(AppTheme.Colors.textPrimary)
            }
            .listRowBackground(AppTheme.Colors.surface)

            NavigationLink {
                ImportPreviewView(importMode: .xlsx)
            } label: {
                Label("从课表文件导入", systemImage: "doc.text")
                    .foregroundStyle(AppTheme.Colors.textPrimary)
            }
            .listRowBackground(AppTheme.Colors.surface)
        } header: {
            Text("导入")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
    }
}

#Preview {
    NavigationStack {
        DataManagerView()
            .modelContainer(PreviewData.container)
    }
}
