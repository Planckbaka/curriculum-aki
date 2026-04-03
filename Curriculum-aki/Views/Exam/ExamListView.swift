import SwiftUI
import SwiftData

/// List of all exams sorted by date, with countdown display.
struct ExamListView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var showAddExam = false
    @State private var editingExam: Exam?
    @State private var examToDelete: Exam?
    @State private var showDeleteConfirmation = false

    @Query(sort: \Exam.examDate)
    private var exams: [Exam]

    var body: some View {
        examList
            .navigationTitle("考试日程")
            .toolbar { toolbarContent }
            .sheet(isPresented: $showAddExam) {
                NavigationStack {
                    ExamEditView(exam: nil)
                }
            }
            .sheet(item: $editingExam) { exam in
                NavigationStack {
                    ExamEditView(exam: exam)
                }
            }
            .alert("删除考试", isPresented: $showDeleteConfirmation) {
                Button("取消", role: .cancel) {}
                Button("删除", role: .destructive) {
                    if let exam = examToDelete {
                        withAnimation {
                            modelContext.delete(exam)
                        }
                        examToDelete = nil
                    }
                }
            } message: {
                if let exam = examToDelete {
                    Text("确定要删除「\(exam.name)」吗？此操作不可撤销。")
                }
            }
    }
}

// MARK: - Content

extension ExamListView {
    private var examList: some View {
        Group {
            if exams.isEmpty {
                emptyState
            } else {
                examRows
            }
        }
    }

    private var emptyState: some View {
        EmptyStateView(
            icon: "doc.text.magnifyingglass",
            title: "暂无考试",
            description: "点击右上角 + 添加考试日程",
            action: { showAddExam = true },
            actionTitle: "添加考试"
        )
    }

    private var examRows: some View {
        List {
            ForEach(exams) { exam in
                examRow(exam)
            }
            .onDelete(perform: deleteExams)
            .listRowBackground(AppTheme.Colors.surface)
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.Colors.background)
    }

    private func examRow(_ exam: Exam) -> some View {
        Button {
            editingExam = exam
        } label: {
            HStack(spacing: AppTheme.Spacing.md) {
                countdownBadge(exam)

                VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                    Text(exam.name)
                        .font(AppTheme.Typography.cardTitle())
                        .foregroundStyle(AppTheme.Colors.textPrimary)

                    HStack(spacing: AppTheme.Spacing.sm) {
                        Label(examDateString(exam), systemImage: "calendar")
                        Label(exam.timeRangeText, systemImage: "clock")
                    }
                    .font(AppTheme.Typography.caption())
                    .foregroundStyle(AppTheme.Colors.textSecondary)

                    if !exam.location.isEmpty {
                        Label(exam.location, systemImage: "location")
                            .font(AppTheme.Typography.caption())
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                    }

                    if let courseName = exam.course?.name {
                        Text(courseName)
                            .font(AppTheme.Typography.badge())
                            .foregroundStyle(AppTheme.Colors.accent)
                    }
                }

                Spacer()
            }
        }
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                examToDelete = exam
                showDeleteConfirmation = true
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(examAccessibilityText(exam))
    }

    private func countdownBadge(_ exam: Exam) -> some View {
        VStack(spacing: AppTheme.Spacing.xs) {
            Text(exam.countdownText)
                .font(AppTheme.Typography.badge())
                .foregroundStyle(countdownColor(exam))
        }
        .padding(.horizontal, AppTheme.Spacing.sm)
        .padding(.vertical, AppTheme.Spacing.xs)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sharp)
                .fill(countdownColor(exam).opacity(0.15))
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sharp)
                .stroke(countdownColor(exam).opacity(0.3), lineWidth: 1)
        )
    }

    private func countdownColor(_ exam: Exam) -> Color {
        let days = exam.daysUntil
        if days < 0 {
            return AppTheme.Colors.textSecondary
        } else if days == 0 {
            return AppTheme.Colors.error
        } else if days <= 3 {
            return AppTheme.Colors.warning
        } else {
            return AppTheme.Colors.accent
        }
    }
}

// MARK: - Toolbar

extension ExamListView {
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                showAddExam = true
            } label: {
                Image(systemName: "plus")
            }
            .accessibilityLabel("添加考试")
        }
    }
}

// MARK: - Delete

extension ExamListView {
    private func deleteExams(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(exams[index])
        }
    }
}

// MARK: - Helpers

extension ExamListView {
    /// Cached date formatter for exam date strings.
    private static let examDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.locale = Locale(identifier: "zh_CN")
        return formatter
    }()

    private func examDateString(_ exam: Exam) -> String {
        Self.examDateFormatter.string(from: exam.examDate)
    }

    private func examAccessibilityText(_ exam: Exam) -> String {
        var parts = [exam.name]
        parts.append(exam.countdownText)
        parts.append(exam.timeRangeText)
        if !exam.location.isEmpty {
            parts.append(exam.location)
        }
        return parts.joined(separator: ", ")
    }
}

#Preview("Exam List") {
    NavigationStack {
        ExamListView()
            .modelContainer(PreviewData.container)
    }
}
