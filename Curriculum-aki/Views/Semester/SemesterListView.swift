import SwiftUI
import SwiftData

/// Semester list with create/switch/delete functionality.
struct SemesterListView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var showAddSemester = false
    @State private var editingSemester: Semester?
    @State private var semesterToDelete: Semester?
    @State private var showDeleteConfirmation = false

    @Query(sort: \Semester.startDate, order: .reverse)
    private var semesters: [Semester]

    var body: some View {
        semesterList
            .navigationTitle("学期管理")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .sheet(isPresented: $showAddSemester) {
                NavigationStack {
                    SemesterEditView(semester: nil)
                }
            }
            .sheet(item: $editingSemester) { semester in
                NavigationStack {
                    SemesterEditView(semester: semester)
                }
            }
            .alert("删除学期", isPresented: $showDeleteConfirmation) {
                Button("取消", role: .cancel) {}
                Button("删除", role: .destructive) {
                    if let semester = semesterToDelete {
                        HapticManager.shared.heavyAction()
                        withAnimation(AppTheme.Animation.spring) {
                            modelContext.delete(semester)
                        }
                        semesterToDelete = nil
                    }
                }
            } message: {
                if let semester = semesterToDelete {
                    Text("确定要删除「\(semester.name)」吗？关联的课程也会被删除。")
                }
            }
    }
}

// MARK: - Content

extension SemesterListView {
    private var semesterList: some View {
        Group {
            if semesters.isEmpty {
                emptyState
            } else {
                semesterRows
            }
        }
    }

    private var emptyState: some View {
        EmptyStateView(config: .noSemesters)
    }

    private var semesterRows: some View {
        List {
            ForEach(semesters) { semester in
                semesterRow(semester)
            }
            .listRowBackground(AppTheme.Colors.surface)
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.Colors.background)
    }

    private func semesterRow(_ semester: Semester) -> some View {
        Button {
            HapticManager.shared.buttonTap()
            editingSemester = semester
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                    HStack(spacing: AppTheme.Spacing.sm) {
                        Text(semester.name)
                            .font(AppTheme.Typography.cardTitle())
                            .foregroundStyle(AppTheme.Colors.textPrimary)
                        if semester.isCurrent {
                            Text("当前")
                                .font(AppTheme.Typography.badge())
                                .foregroundStyle(AppTheme.Colors.textPrimary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(AppTheme.Colors.accent)
                                .clipShape(Capsule())
                        }
                    }
                    Text(dateRangeText(semester))
                        .font(AppTheme.Typography.caption())
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                    Text("\(semester.totalWeeks) 周, \(semester.courses.count) 门课程")
                        .font(AppTheme.Typography.caption())
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                }

                Spacer()

                if !semester.isCurrent {
                    Button {
                        HapticManager.shared.buttonTap()
                        setCurrentSemester(semester)
                    } label: {
                        Text("切换")
                            .font(AppTheme.Typography.caption())
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
        }
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                semesterToDelete = semester
                showDeleteConfirmation = true
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText(semester))
    }
}

// MARK: - Toolbar

extension SemesterListView {
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                HapticManager.shared.buttonTap()
                showAddSemester = true
            } label: {
                Image(systemName: "plus")
            }
            .accessibilityLabel("添加学期")
        }
    }
}

// MARK: - Actions

extension SemesterListView {
    private func setCurrentSemester(_ semester: Semester) {
        let vm = SemesterViewModel()
        do {
            try vm.setCurrentSemester(semester, context: modelContext)
        } catch {
            // Error handled silently; SwiftData will still update
        }
    }
}

// MARK: - Helpers

extension SemesterListView {
    private func dateRangeText(_ semester: Semester) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.locale = Locale(identifier: "zh_CN")
        return "\(formatter.string(from: semester.startDate)) - \(formatter.string(from: semester.endDate))"
    }

    private func accessibilityText(_ semester: Semester) -> String {
        var parts = [semester.name]
        if semester.isCurrent { parts.append("当前学期") }
        parts.append("\(semester.totalWeeks) 周")
        parts.append("\(semester.courses.count) 门课程")
        return parts.joined(separator: ", ")
    }
}

#Preview("Semester List") {
    NavigationStack {
        SemesterListView()
            .modelContainer(PreviewData.container)
    }
}
