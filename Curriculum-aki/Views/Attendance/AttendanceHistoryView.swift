import SwiftUI
import SwiftData

/// Attendance history list grouped by course with date filtering.
struct AttendanceHistoryView: View {
    @State private var viewModel: AttendanceViewModel
    @State private var showFilterSheet = false
    @State private var filterStartDate: Date?
    @State private var filterEndDate: Date?
    @State private var filterCourse: Course?

    @Query(sort: \Course.name) private var courses: [Course]

    init(modelContext: ModelContext) {
        _viewModel = State(wrappedValue: AttendanceViewModel(modelContext: modelContext))
    }

    var body: some View {
        historyContent
            .navigationTitle("考勤记录")
            .toolbar { toolbarContent }
            .sheet(isPresented: $showFilterSheet) {
                filterSheet
            }
            .onAppear {
                viewModel.loadAttendances()
            }
    }
}

// MARK: - Content

extension AttendanceHistoryView {
    private var historyContent: some View {
        Group {
            if viewModel.attendances.isEmpty {
                emptyState
            } else {
                attendanceList
            }
        }
        .background(AppTheme.Colors.background)
    }

    private var emptyState: some View {
        VStack(spacing: AppTheme.Spacing.md) {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 48))
                .foregroundStyle(AppTheme.Colors.textSecondary)
            Text("暂无考勤记录")
                .font(AppTheme.Typography.sectionTitle())
                .foregroundStyle(AppTheme.Colors.textSecondary)
            Text("在课程详情中点击「记录考勤」添加")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var attendanceList: some View {
        List {
            overviewSection

            ForEach(viewModel.groupedByCourse(), id: \.course.id) { group in
                courseSection(course: group.course, records: group.records)
            }
        }
        .scrollContentBackground(.hidden)
    }

    private var overviewSection: some View {
        Section {
            let (rate, total) = viewModel.overallAttendanceRate()
            HStack(spacing: AppTheme.Spacing.lg) {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                    Text("总出勤率")
                        .font(AppTheme.Typography.caption())
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                    Text(String(format: "%.0f%%", rate * 100))
                        .font(AppTheme.Typography.heroTitle())
                        .foregroundStyle(rateColor(rate))
                }

                Spacer()

                VStack(alignment: .trailing, spacing: AppTheme.Spacing.xs) {
                    Text("总记录数")
                        .font(AppTheme.Typography.caption())
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                    Text("\(total)")
                        .font(AppTheme.Typography.heroTitle())
                        .foregroundStyle(AppTheme.Colors.textPrimary)
                }
            }
        } header: {
            Text("总览")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
        .listRowBackground(AppTheme.Colors.surface)
    }

    private func courseSection(course: Course, records: [Attendance]) -> some View {
        Section {
            ForEach(records) { record in
                attendanceRow(record)
            }
        } header: {
            courseSectionHeader(course: course)
        }
        .listRowBackground(AppTheme.Colors.surface)
    }

    private func courseSectionHeader(course: Course) -> some View {
        let stats = viewModel.attendanceRate(for: course)
        return HStack(spacing: AppTheme.Spacing.sm) {
            RoundedRectangle(cornerRadius: 2)
                .fill(Color(hex: course.colorHex))
                .frame(width: 3, height: 16)

            Text(course.name)
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textPrimary)

            Spacer()

            Text(String(format: "%.0f%%", stats.rate * 100))
                .font(AppTheme.Typography.badge())
                .foregroundStyle(rateColor(stats.rate))

            if stats.absentCount > 0 {
                Text("缺\(stats.absentCount)次")
                    .font(AppTheme.Typography.badge())
                    .foregroundStyle(AppTheme.Colors.error)
            }

            Text("\(stats.total)次")
                .font(AppTheme.Typography.badge())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
    }

    private func attendanceRow(_ record: Attendance) -> some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            Image(systemName: record.status.systemImage)
                .foregroundStyle(Color(hex: record.status.colorHex))
                .frame(width: 20)

            Text(formattedDate(record.date))
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textPrimary)

            Spacer()

            Text(record.status.displayName)
                .font(AppTheme.Typography.badge())
                .foregroundStyle(Color(hex: record.status.colorHex))
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(formattedDate(record.date)), \(record.status.displayName)")
    }
}

// MARK: - Filter Sheet

extension AttendanceHistoryView {
    private var filterSheet: some View {
        NavigationStack {
            Form {
                courseFilterSection
                dateFilterSection
                resetFilterSection
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.Colors.background)
            .navigationTitle("筛选")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") {
                        applyFilter()
                        showFilterSheet = false
                    }
                    .foregroundStyle(AppTheme.Colors.accent)
                }
            }
        }
    }

    private var courseFilterSection: some View {
        Section {
            Button {
                filterCourse = nil
            } label: {
                HStack {
                    Text("全部课程")
                        .foregroundStyle(AppTheme.Colors.textPrimary)
                    Spacer()
                    if filterCourse == nil {
                        Image(systemName: "checkmark")
                            .foregroundStyle(AppTheme.Colors.accent)
                    }
                }
            }

            ForEach(courses) { course in
                Button {
                    filterCourse = course
                } label: {
                    HStack(spacing: AppTheme.Spacing.sm) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color(hex: course.colorHex))
                            .frame(width: 3, height: 16)

                        Text(course.name)
                            .foregroundStyle(AppTheme.Colors.textPrimary)

                        Spacer()

                        if filterCourse?.id == course.id {
                            Image(systemName: "checkmark")
                                .foregroundStyle(AppTheme.Colors.accent)
                        }
                    }
                }
            }
        } header: {
            Text("课程")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
        .listRowBackground(AppTheme.Colors.surface)
    }

    private var dateFilterSection: some View {
        Section {
            DatePicker(
                "开始日期",
                selection: Binding(
                    get: { filterStartDate ?? Date() },
                    set: { filterStartDate = $0 }
                ),
                displayedComponents: .date
            )
            .foregroundStyle(AppTheme.Colors.textPrimary)

            DatePicker(
                "结束日期",
                selection: Binding(
                    get: { filterEndDate ?? Date() },
                    set: { filterEndDate = $0 }
                ),
                displayedComponents: .date
            )
            .foregroundStyle(AppTheme.Colors.textPrimary)
        } header: {
            Text("日期范围")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
        .listRowBackground(AppTheme.Colors.surface)
    }

    private var resetFilterSection: some View {
        Section {
            Button("重置筛选") {
                filterCourse = nil
                filterStartDate = nil
                filterEndDate = nil
                applyFilter()
            }
            .foregroundStyle(AppTheme.Colors.error)
        }
        .listRowBackground(AppTheme.Colors.surface)
    }

    private func applyFilter() {
        viewModel.loadAttendances(
            from: filterStartDate,
            to: filterEndDate,
            course: filterCourse
        )
    }
}

// MARK: - Toolbar

extension AttendanceHistoryView {
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                HapticManager.shared.buttonTap()
                showFilterSheet = true
            } label: {
                Image(systemName: "line.3.horizontal.decrease.circle")
            }
            .accessibilityLabel("筛选考勤记录")
        }
    }
}

// MARK: - Helpers

extension AttendanceHistoryView {
    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        formatter.locale = Locale(identifier: "zh_CN")
        return formatter.string(from: date)
    }

    private func rateColor(_ rate: Double) -> Color {
        if rate >= 0.9 {
            return AppTheme.Colors.success
        } else if rate >= 0.7 {
            return AppTheme.Colors.warning
        } else {
            return AppTheme.Colors.error
        }
    }
}

#Preview("Attendance History") {
    NavigationStack {
        AttendanceHistoryView(modelContext: PreviewData.container.mainContext)
            .modelContainer(PreviewData.container)
    }
}
