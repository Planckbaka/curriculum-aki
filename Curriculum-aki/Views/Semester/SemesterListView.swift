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
                        modelContext.delete(semester)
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
        ContentUnavailableView(
            "暂无学期",
            systemImage: "calendar.badge.plus",
            description: Text("点击右上角 + 创建学期")
        )
    }

    private var semesterRows: some View {
        List {
            ForEach(semesters) { semester in
                semesterRow(semester)
            }
        }
    }

    private func semesterRow(_ semester: Semester) -> some View {
        Button {
            editingSemester = semester
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(semester.name)
                            .font(.headline)
                        if semester.isCurrent {
                            Text("当前")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.accentColor)
                                .clipShape(Capsule())
                        }
                    }
                    Text(dateRangeText(semester))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("\(semester.totalWeeks) 周, \(semester.courses.count) 门课程")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if !semester.isCurrent {
                    Button {
                        setCurrentSemester(semester)
                    } label: {
                        Text("切换")
                            .font(.caption)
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
