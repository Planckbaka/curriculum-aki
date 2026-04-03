import SwiftUI
import SwiftData

/// The weekly schedule grid: 7 columns (Mon-Sun) x time period rows.
struct WeekScheduleGridView: View {
    let scheduleItems: [ScheduleItem]
    let selectedWeek: Int
    let onCourseTap: (ScheduleItem) -> Void
    let onCourseLongPress: (ScheduleItem) -> Void

    @Query(sort: \Attendance.date) private var allAttendances: [Attendance]

    private let weekdays = Weekday.allCases
    private let hourHeight: CGFloat = 60
    private let headerHeight: CGFloat = 28
    private let timeColumnWidth: CGFloat = 36.0
    private let earliestHour = AppConstants.earliestHour
    private let latestHour = AppConstants.latestHour

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            ZStack(alignment: .topLeading) {
                timeColumn
                weekdayGrid
                courseBlocks
                CurrentTimeIndicatorView()
            }
        }
    }

    // MARK: - Time Column

    private var timeColumn: some View {
        VStack(spacing: 0) {
            Spacer().frame(height: headerHeight)
            ForEach(earliestHour..<latestHour, id: \.self) { hour in
                HStack {
                    Text(String(format: "%d:00", hour))
                        .font(AppTheme.Typography.badge())
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        .frame(width: timeColumnWidth - 8, alignment: .trailing)
                    Spacer()
                }
                .frame(height: hourHeight)
            }
        }
    }

    // MARK: - Weekday Grid

    private var weekdayGrid: some View {
        VStack(spacing: 0) {
            weekdayHeader
            gridLines
        }
        .padding(.leading, timeColumnWidth)
    }

    private var weekdayHeader: some View {
        HStack(spacing: 1) {
            ForEach(weekdays) { weekday in
                Text(weekday.displayName)
                    .font(AppTheme.Typography.badge())
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(height: headerHeight)
    }

    private var gridLines: some View {
        Canvas { context, size in
            for hour in earliestHour..<latestHour {
                let hourY = CGFloat(hour - earliestHour) * hourHeight
                context.stroke(
                    Path { p in
                        p.move(to: CGPoint(x: 0, y: hourY))
                        p.addLine(to: CGPoint(x: size.width, y: hourY))
                    },
                    with: .color(AppTheme.Colors.separator),
                    lineWidth: 0.5
                )
            }
        }
        .frame(height: totalGridHeight)
    }

    // MARK: - Course Blocks

    private var courseBlocks: some View {
        HStack(spacing: 1) {
            Spacer().frame(width: timeColumnWidth)
            ForEach(weekdays) { weekday in
                let items = filteredItems(for: weekday.rawValue)
                GeometryReader { geo in
                    ZStack(alignment: .topLeading) {
                        ForEach(items) { item in
                            courseBlockPosition(item, in: geo.size)
                        }
                    }
                }
                .frame(height: totalGridHeight)
            }
        }
    }

    private func courseBlockPosition(_ item: ScheduleItem, in size: CGSize) -> some View {
        let yOffset = CGFloat(item.startHour - earliestHour) * hourHeight +
            CGFloat(item.startMinute) / 60.0 * hourHeight
        let duration = CGFloat(
            (item.endHour * 60 + item.endMinute) - (item.startHour * 60 + item.startMinute)
        )
        let height = duration / 60.0 * hourHeight

        return CourseBlockView(
            item: item,
            attendanceStatus: attendanceStatus(for: item),
            onTap: { onCourseTap(item) },
            onLongPress: { onCourseLongPress(item) }
        )
        .offset(y: yOffset)
        .frame(height: max(height, 20))
        .transition(AppTheme.Animation.cardTransition())
        .animation(AppTheme.Animation.spring, value: item.id)
    }

    // MARK: - Helpers

    private var totalGridHeight: CGFloat {
        CGFloat(latestHour - earliestHour) * hourHeight
    }

    private func filteredItems(for weekday: Int) -> [ScheduleItem] {
        scheduleItems.filter { item in
            item.weekday == weekday &&
            item.startWeek <= selectedWeek &&
            item.endWeek >= selectedWeek &&
            ConflictDetector.weekTypeActive(item.weekType, forWeek: selectedWeek)
        }
    }

    private func attendanceStatus(for item: ScheduleItem) -> AttendanceStatus? {
        guard let courseId = item.course?.id else { return nil }
        let today = Date()
        let startOfDay = today.startOfDay
        let endOfDay = startOfDay.adding(days: 1)

        return allAttendances.first { record in
            record.course?.id == courseId &&
            record.date >= startOfDay &&
            record.date < endOfDay
        }?.status
    }
}

#Preview("Week Schedule Grid") {
    let course = Course(name: "高等数学", instructor: "张教授", location: "A-301")
    let item = ScheduleItem(weekday: 1, startHour: 8, endHour: 9, endMinute: 35)
    item.course = course
    return WeekScheduleGridView(
        scheduleItems: [item],
        selectedWeek: 1,
        onCourseTap: { _ in },
        onCourseLongPress: { _ in }
    )
}
