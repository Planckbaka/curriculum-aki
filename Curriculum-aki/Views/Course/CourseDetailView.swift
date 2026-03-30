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
                    .foregroundStyle(.secondary)
                Spacer()
                Circle()
                    .fill(Color(hex: course.colorHex))
                    .frame(width: 20, height: 20)
            }
        } header: {
            Text("课程信息")
        }
    }

    private func infoRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
        }
    }

    private var scheduleItemsSection: some View {
        Section {
            if course.scheduleItems.isEmpty {
                Text("暂无上课时段")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(course.scheduleItems) { item in
                    scheduleItemRow(item)
                }
            }
        } header: {
            Text("上课时段 (\(course.scheduleItems.count))")
        }
    }

    private func scheduleItemRow(_ item: ScheduleItem) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(weekdayName(item.weekday))
                    .font(.subheadline.weight(.medium))
                Text(timeRangeText(item))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(item.weekType.displayName)
                    .font(.caption)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color(.systemGray5))
                    .clipShape(Capsule())
                Text("第\(item.startWeek)-\(item.endWeek)周")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Toolbar

extension CourseDetailView {
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button {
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
