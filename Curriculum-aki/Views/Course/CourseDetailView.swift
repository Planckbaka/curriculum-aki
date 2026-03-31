import SwiftUI
import SwiftData

/// Read-only course detail view showing course info and schedule items.
struct CourseDetailView: View {
    let course: Course
    @Environment(\.dismiss) private var dismiss
    @State private var showEdit = false

    var body: some View {
        detailContent
            .navigationTitle(course.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .sheet(isPresented: $showEdit) {
                NavigationStack {
                    CourseEditView(course: course)
                }
            }
    }
}

// MARK: - Content

extension CourseDetailView {
    private var detailContent: some View {
        List {
            courseInfoSection
            scheduleItemsSection
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.Colors.background)
    }

    private var courseInfoSection: some View {
        Section {
            infoRow(label: "课程名", value: course.name)
            if !course.instructor.isEmpty {
                infoRow(label: "教师", value: course.instructor)
            }
            if !course.location.isEmpty {
                infoRow(label: "教室", value: course.location)
            }
            HStack {
                Text("颜色")
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                Spacer()
                HexagonShape()
                    .fill(Color(hex: course.colorHex))
                    .frame(width: 20, height: 20)
            }
        } header: {
            Text("课程信息")
        }
        .listRowBackground(AppTheme.Colors.surface)
    }

    private func infoRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(AppTheme.Colors.textSecondary)
            Spacer()
            Text(value)
                .foregroundStyle(AppTheme.Colors.textPrimary)
        }
    }

    private var scheduleItemsSection: some View {
        Section {
            if course.scheduleItems.isEmpty {
                Text("暂无上课时段")
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            } else {
                ForEach(course.scheduleItems) { item in
                    scheduleItemRow(item)
                }
            }
        } header: {
            Text("上课时段 (\(course.scheduleItems.count))")
        }
        .listRowBackground(AppTheme.Colors.surface)
    }

    private func scheduleItemRow(_ item: ScheduleItem) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                Text(weekdayName(item.weekday))
                    .font(AppTheme.Typography.caption())
                    .foregroundStyle(AppTheme.Colors.textPrimary)
                Text(timeRangeText(item))
                    .font(AppTheme.Typography.badge())
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: AppTheme.Spacing.xs) {
                Text(item.weekType.displayName)
                    .font(AppTheme.Typography.badge())
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(AppTheme.Colors.elevated)
                    .clipShape(Capsule())
                Text("第\(item.startWeek)-\(item.endWeek)周")
                    .font(AppTheme.Typography.badge())
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            }
        }
    }
}

// MARK: - Toolbar

extension CourseDetailView {
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                HapticManager.shared.buttonTap()
                showEdit = true
            } label: {
                Text("编辑")
            }
            .accessibilityLabel("编辑课程")
        }
    }
}

// MARK: - Helpers

extension CourseDetailView {
    private func weekdayName(_ weekday: Int) -> String {
        Weekday(rawValue: weekday)?.displayName ?? "未知"
    }

    private func timeRangeText(_ item: ScheduleItem) -> String {
        String(format: "%d:%02d - %d:%02d",
               item.startHour, item.startMinute,
               item.endHour, item.endMinute)
    }
}

#Preview("Course Detail") {
    NavigationStack {
        CourseDetailView(course: {
            let course = Course(name: "高等数学", instructor: "张教授", location: "A-301")
            return course
        }())
        .modelContainer(PreviewData.container)
    }
}
