import SwiftUI
import SwiftData

/// Read-only course detail view showing course info, schedule items, and attendance.
struct CourseDetailView: View {
    let course: Course
    @Environment(\.dismiss) private var dismiss
    @State private var showEdit = false
    @State private var showAttendanceRecord = false

    @Query(sort: \Attendance.date, order: .reverse)
    private var allAttendances: [Attendance]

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
            .sheet(isPresented: $showAttendanceRecord) {
                AttendanceRecordView(course: course, scheduleItem: nil)
            }
    }
}

// MARK: - Content

extension CourseDetailView {
    private var detailContent: some View {
        List {
            courseInfoSection
            attendanceSection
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

    private var attendanceSection: some View {
        Section {
            Button {
                HapticManager.shared.buttonTap()
                showAttendanceRecord = true
            } label: {
                Label("记录考勤", systemImage: "checkmark.circle")
                    .foregroundStyle(AppTheme.Colors.accent)
            }

            let courseAttendances = allAttendances.filter { $0.course?.id == course.id }
            if courseAttendances.isEmpty {
                Text("暂无考勤记录")
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            } else {
                attendanceStatsRow(courseAttendances)
                ForEach(courseAttendances.prefix(5)) { record in
                    attendanceRecordRow(record)
                }
            }
        } header: {
            Text("考勤 (\(allAttendances.filter { $0.course?.id == course.id }.count))")
        }
        .listRowBackground(AppTheme.Colors.surface)
    }

    private func attendanceStatsRow(_ records: [Attendance]) -> some View {
        let total = records.count
        let presentOrLate = records.filter {
            $0.status == .present || $0.status == .late
        }.count
        let rate = total > 0 ? Double(presentOrLate) / Double(total) : 0

        return HStack(spacing: AppTheme.Spacing.md) {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                Text("出勤率")
                    .font(AppTheme.Typography.caption())
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                Text(String(format: "%.0f%%", rate * 100))
                    .font(AppTheme.Typography.cardTitle())
                    .foregroundStyle(rate >= 0.9 ? AppTheme.Colors.success : rate >= 0.7 ? AppTheme.Colors.warning : AppTheme.Colors.error)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: AppTheme.Spacing.xs) {
                Text("缺课次数")
                    .font(AppTheme.Typography.caption())
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                let absentCount = records.filter { $0.status == .absent }.count
                Text("\(absentCount)")
                    .font(AppTheme.Typography.cardTitle())
                    .foregroundStyle(absentCount > 0 ? AppTheme.Colors.error : AppTheme.Colors.success)
            }
        }
    }

    private func attendanceRecordRow(_ record: Attendance) -> some View {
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

    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        formatter.locale = Locale(identifier: "zh_CN")
        return formatter.string(from: date)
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
