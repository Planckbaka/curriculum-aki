import SwiftUI
import SwiftData

/// View for selecting a semester and exporting data to JSON, XLSX, or iCal.
struct ExportOptionsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Semester.startDate, order: .reverse) private var semesters: [Semester]
    @State private var exportViewModel = ExportViewModel()
    @State private var selectedSemester: Semester?

    var body: some View {
        VStack(spacing: AppTheme.Spacing.lg) {
            if semesters.isEmpty {
                emptyStateView
            } else {
                semesterPickerSection
                formatPickerSection
                exportButton
            }
        }
        .padding(AppTheme.Spacing.lg)
        .navigationTitle("导出数据")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $exportViewModel.showShareSheet) {
            if let url = exportViewModel.exportedFileURL {
                ShareSheet(activityItems: [url])
            }
        }
        .alert("导出失败", isPresented: .constant(exportViewModel.errorMessage != nil)) {
            Button("确定") { exportViewModel.errorMessage = nil }
        } message: {
            Text(exportViewModel.errorMessage ?? "")
        }
    }

    // MARK: - Subviews

    private var emptyStateView: some View {
        VStack(spacing: AppTheme.Spacing.md) {
            Image(systemName: "tray")
                .font(.system(size: 48))
                .foregroundStyle(AppTheme.Colors.textSecondary)

            Text("没有学期数据可导出")
                .font(AppTheme.Typography.sectionTitle())
                .foregroundStyle(AppTheme.Colors.textPrimary)

            Text("请先创建一个学期")
                .font(AppTheme.Typography.body())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
    }

    private var semesterPickerSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Text("选择学期")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)

            Picker("学期", selection: $selectedSemester) {
                ForEach(semesters, id: \.id) { semester in
                    Text(semester.name).tag(semester as Semester?)
                }
            }
            .pickerStyle(.menu)
            .tint(AppTheme.Colors.accent)
            .accessibilityLabel("选择学期")
            .accessibilityValue(selectedSemester?.name ?? "未选择")
        }
    }

    private var formatPickerSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Text("导出格式")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)

            Picker("格式", selection: $exportViewModel.exportFormat) {
                ForEach(ExportViewModel.ExportFormat.allCases, id: \.self) { format in
                    Text(format.displayName).tag(format)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityLabel("导出格式")
        }
    }

    private var exportButton: some View {
        Button {
            HapticManager.shared.buttonTap()
            if let semester = selectedSemester {
                exportViewModel.exportSemester(semester)
            }
        } label: {
            HStack {
                if exportViewModel.isExporting {
                    ProgressView()
                        .tint(AppTheme.Colors.background)
                } else {
                    Image(systemName: "square.and.arrow.up")
                }
                Text(exportButtonLabel)
            }
            .font(AppTheme.Typography.cardTitle())
            .foregroundStyle(AppTheme.Colors.background)
            .frame(maxWidth: .infinity)
            .padding(AppTheme.Spacing.md)
            .background(AppTheme.Gradients.amberAccent)
            .clipShape(ChamferedCornerShape())
        }
        .disabled(selectedSemester == nil || exportViewModel.isExporting)
        .accessibilityLabel(exportButtonLabel)
        .accessibilityHint("导出所选学期的数据")
    }

    /// Dynamic button label based on selected export format.
    private var exportButtonLabel: String {
        switch exportViewModel.exportFormat {
        case .json:
            "导出 JSON 备份"
        case .xlsx:
            "导出 XLSX 课表"
        case .ics:
            "导出 iCal 日历"
        }
    }
}

// MARK: - Share Sheet (UIActivityViewController wrapper)

struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Preview

#Preview {
    NavigationStack {
        ExportOptionsView()
    }
    .modelContainer(PreviewData.container)
}
