import SwiftUI
import SwiftData
import UniformTypeIdentifiers

// MARK: - Import Mode

/// Determines which file type the import preview handles.
enum ImportMode: Sendable {
    case json
    case xlsx

    /// The allowed UTTypes for the file importer.
    var allowedContentTypes: [UTType] {
        switch self {
        case .json:
            return [.json]
        case .xlsx:
            // XLSX is not a built-in UTType; create from extension.
            if let xlsxType = UTType(filenameExtension: "xlsx", conformingTo: .data) {
                return [xlsxType]
            }
            return [.data]
        }
    }

    /// Title text shown on the pick-file screen.
    var pickFileTitle: String {
        switch self {
        case .json:
            "选择 JSON 备份文件"
        case .xlsx:
            "选择课表文件"
        }
    }

    /// Description text shown on the pick-file screen.
    var pickFileDescription: String {
        switch self {
        case .json:
            "从之前导出的 JSON 文件恢复学期数据"
        case .xlsx:
            "从教务系统导出的 .xlsx 课表文件导入课程"
        }
    }

    /// Loading text while parsing.
    var loadingText: String {
        switch self {
        case .json:
            "正在解析备份文件..."
        case .xlsx:
            "正在解析课表文件..."
        }
    }
}

// MARK: - Import Preview View

/// Preview view shown after importing a JSON or XLSX file, before committing data.
/// Displays backup summary, course list, and detected conflicts.
struct ImportPreviewView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var importViewModel = ImportViewModel()
    @State private var isFileImporterPresented = false
    @State private var showConflictResolve = false
    @State private var currentWeek = 1

    /// The import mode: JSON backup or XLSX course schedule.
    /// Defaults to `.json` for backward compatibility.
    var importMode: ImportMode = .json

    var body: some View {
        VStack(spacing: AppTheme.Spacing.lg) {
            if importViewModel.isImporting {
                loadingView
            } else if importViewModel.isPreviewReady, let backup = importViewModel.backup {
                previewContent(backup: backup)
            } else {
                pickFileView
            }
        }
        .padding(AppTheme.Spacing.lg)
        .navigationTitle("导入数据")
        .navigationBarTitleDisplayMode(.inline)
        .fileImporter(
            isPresented: $isFileImporterPresented,
            allowedContentTypes: importMode.allowedContentTypes,
            allowsMultipleSelection: false
        ) { result in
            handleFileResult(result)
        }
        .navigationDestination(isPresented: $showConflictResolve) {
            ConflictResolveView(importViewModel: importViewModel)
        }
        .alert("导入失败", isPresented: .constant(importViewModel.errorMessage != nil)) {
            Button("确定") { importViewModel.errorMessage = nil }
        } message: {
            Text(importViewModel.errorMessage ?? "")
        }
        .onAppear {
            computeCurrentWeek()
        }
    }

    // MARK: - Subviews

    private var loadingView: some View {
        VStack(spacing: AppTheme.Spacing.md) {
            ProgressView()
                .tint(AppTheme.Colors.accent)
            Text(importMode.loadingText)
                .font(AppTheme.Typography.body())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var pickFileView: some View {
        VStack(spacing: AppTheme.Spacing.md) {
            Image(systemName: "doc.badge.plus")
                .font(.system(size: 48))
                .foregroundStyle(AppTheme.Colors.textSecondary)
                .accessibilityHidden(true)

            Text(importMode.pickFileTitle)
                .font(AppTheme.Typography.sectionTitle())
                .foregroundStyle(AppTheme.Colors.textPrimary)

            Text(importMode.pickFileDescription)
                .font(AppTheme.Typography.body())
                .foregroundStyle(AppTheme.Colors.textSecondary)
                .multilineTextAlignment(.center)

            Button {
                HapticManager.shared.buttonTap()
                isFileImporterPresented = true
            } label: {
                HStack {
                    Image(systemName: "folder")
                    Text("选择文件")
                }
                .font(AppTheme.Typography.cardTitle())
                .foregroundStyle(AppTheme.Colors.background)
                .frame(maxWidth: .infinity)
                .padding(AppTheme.Spacing.md)
                .background(AppTheme.Gradients.amberAccent)
                .clipShape(ChamferedCornerShape())
            }
            .accessibilityLabel("选择文件")
            .accessibilityHint(importMode.pickFileDescription)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func previewContent(backup: CurriculumBackup) -> some View {
        ScrollView {
            VStack(spacing: AppTheme.Spacing.lg) {
                backupSummaryCard(backup: backup)
                courseListCard(backup: backup)

                if !importViewModel.conflicts.isEmpty {
                    conflictsWarningCard
                }

                actionButtons
            }
        }
    }

    private func backupSummaryCard(backup: CurriculumBackup) -> some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Text("备份信息")
                .font(AppTheme.Typography.sectionTitle())
                .foregroundStyle(AppTheme.Colors.textPrimary)

            HStack {
                Label(backup.semester.name, systemImage: "calendar")
                    .font(AppTheme.Typography.body())
                    .foregroundStyle(AppTheme.Colors.textPrimary)
                Spacer()
            }

            HStack(spacing: AppTheme.Spacing.xl) {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                    Text("课程数")
                        .font(AppTheme.Typography.caption())
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                    Text("\(importViewModel.courseCount)")
                        .font(AppTheme.Typography.cardTitle())
                        .foregroundStyle(AppTheme.Colors.accent)
                }

                VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                    Text("课表条目")
                        .font(AppTheme.Typography.caption())
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                    Text("\(importViewModel.scheduleItemCount)")
                        .font(AppTheme.Typography.cardTitle())
                        .foregroundStyle(AppTheme.Colors.accent)
                }
            }

            Text("导出时间: \(importViewModel.exportedAtString)")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
        .padding(AppTheme.Spacing.md)
        .background(AppTheme.Colors.surface)
        .clipShape(ChamferedCornerShape())
        .overlay(
            ChamferedCornerShape()
                .stroke(AppTheme.Colors.accent.opacity(0.2), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("备份信息: \(backup.semester.name), \(importViewModel.courseCount) 门课程, \(importViewModel.scheduleItemCount) 条课表")
    }

    private func courseListCard(backup: CurriculumBackup) -> some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Text("课程列表")
                .font(AppTheme.Typography.sectionTitle())
                .foregroundStyle(AppTheme.Colors.textPrimary)

            ForEach(backup.semester.courses, id: \.name) { course in
                HStack {
                    Circle()
                        .fill(Color(hex: course.colorHex))
                        .frame(width: 12, height: 12)
                    Text(course.name)
                        .font(AppTheme.Typography.body())
                        .foregroundStyle(AppTheme.Colors.textPrimary)
                    Spacer()
                    Text("\(course.scheduleItems.count) 条")
                        .font(AppTheme.Typography.caption())
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                }
            }
        }
        .padding(AppTheme.Spacing.md)
        .background(AppTheme.Colors.surface)
        .clipShape(ChamferedCornerShape())
        .overlay(
            ChamferedCornerShape()
                .stroke(AppTheme.Colors.accent.opacity(0.2), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("课程列表: \(backup.semester.courses.map(\.name).joined(separator: "、"))")
    }

    private var conflictsWarningCard: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(AppTheme.Colors.warning)
                Text("检测到 \(importViewModel.conflicts.count) 个冲突")
                    .font(AppTheme.Typography.sectionTitle())
                    .foregroundStyle(AppTheme.Colors.warning)
            }

            ForEach(importViewModel.conflicts) { conflict in
                HStack {
                    VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                        Text("\(conflict.importedCourseName) vs \(conflict.existingCourseName)")
                            .font(AppTheme.Typography.body())
                            .foregroundStyle(AppTheme.Colors.textPrimary)
                        Text(conflict.timeDescription)
                            .font(AppTheme.Typography.caption())
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                    }
                    Spacer()
                }
                .padding(AppTheme.Spacing.xs)
            }
        }
        .padding(AppTheme.Spacing.md)
        .background(AppTheme.Colors.surface)
        .clipShape(ChamferedCornerShape())
        .overlay(
            ChamferedCornerShape()
                .stroke(AppTheme.Colors.warning.opacity(0.3), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("警告: 检测到 \(importViewModel.conflicts.count) 个课程时间冲突")
    }

    private var actionButtons: some View {
        VStack(spacing: AppTheme.Spacing.sm) {
            if importViewModel.conflicts.isEmpty {
                Button {
                    HapticManager.shared.success()
                    importViewModel.commitImport(context: modelContext)
                    importViewModel.reset()
                } label: {
                    HStack {
                        Image(systemName: "checkmark.circle")
                        Text("确认导入")
                    }
                    .font(AppTheme.Typography.cardTitle())
                    .foregroundStyle(AppTheme.Colors.background)
                    .frame(maxWidth: .infinity)
                    .padding(AppTheme.Spacing.md)
                    .background(AppTheme.Gradients.amberAccent)
                    .clipShape(ChamferedCornerShape())
                }
            } else {
                Button {
                    HapticManager.shared.warning()
                    showConflictResolve = true
                } label: {
                    HStack {
                        Image(systemName: "exclamationmark.triangle")
                        Text("解决冲突后导入")
                    }
                    .font(AppTheme.Typography.cardTitle())
                    .foregroundStyle(AppTheme.Colors.background)
                    .frame(maxWidth: .infinity)
                    .padding(AppTheme.Spacing.md)
                    .background(AppTheme.Colors.warning)
                    .clipShape(ChamferedCornerShape())
                }
            }

            Button {
                HapticManager.shared.buttonTap()
                importViewModel.reset()
            } label: {
                Text("取消")
                    .font(AppTheme.Typography.body())
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(AppTheme.Spacing.sm)
            }
        }
    }

    // MARK: - Helpers

    private func handleFileResult(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            importViewModel.importFromFileURL(url, context: modelContext, currentWeek: currentWeek)
        case .failure:
            importViewModel.reset()
        }
    }

    private func computeCurrentWeek() {
        let descriptor = FetchDescriptor<Semester>(
            predicate: #Predicate { $0.isCurrent == true }
        )
        if let semester = try? modelContext.fetch(descriptor).first {
            let calendar = Calendar.current
            let days = calendar.dateComponents([.day], from: semester.startDate, to: Date()).day ?? 0
            currentWeek = max(1, (days / 7) + 1)
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        ImportPreviewView()
    }
    .modelContainer(PreviewData.container)
}
