import WidgetKit
import SwiftUI

// MARK: - Timeline Provider

/// Provides timeline entries for the Curriculum widget.
struct CurriculumTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> CurriculumEntry {
        CurriculumEntry.placeholder
    }

    func getSnapshot(in context: Context) async -> CurriculumEntry {
        if context.isPreview {
            return CurriculumEntry.placeholder
        }
        return loadEntry() ?? CurriculumEntry.placeholder
    }

    func getTimeline(in context: Context) async -> Timeline<CurriculumEntry> {
        let entry = loadEntry() ?? CurriculumEntry.placeholder

        // Refresh at reasonable intervals:
        // - Next refresh at the top of the next hour, or
        // - When a class starts/ends (whichever comes first)
        let now = Date()
        let calendar = Calendar.current

        var refreshDates: [Date] = []

        // Refresh at the top of the next hour
        if let nextHour = calendar.date(byAdding: .hour, value: 1, to: now) {
            let components = calendar.dateComponents([.year, .month, .day, .hour], from: nextHour)
            if let topOfHour = calendar.date(from: components) {
                refreshDates.append(topOfHour)
            }
        }

        // Refresh at each class start/end time today
        for item in entry.items {
            if let startTime = timeToDate(hour: item.startHour, minute: item.startMinute),
               startTime > now {
                refreshDates.append(startTime)
            }
            if let endTime = timeToDate(hour: item.endHour, minute: item.endMinute),
               endTime > now {
                refreshDates.append(endTime)
            }
        }

        // Use the earliest refresh date, or 1 hour from now as fallback
        let nextUpdate = refreshDates.filter { $0 > now }.min()
            ?? calendar.date(byAdding: .hour, value: 1, to: now)
            ?? now.addingTimeInterval(3600)

        return Timeline(entries: [entry], policy: .after(nextUpdate))
    }

    // MARK: - Private

    private func loadEntry() -> CurriculumEntry? {
        guard let data = WidgetScheduleData.load() else {
            return nil
        }

        let now = Date()
        let calendar = Calendar.current
        let currentMinutes = calendar.component(.hour, from: now) * 60 + calendar.component(.minute, from: now)

        // Filter to future or in-progress items
        let activeItems = data.items.filter { item in
            item.endMinutesFromMidnight > currentMinutes
        }

        // Determine current and next class
        let currentClass = data.items.first { item in
            currentMinutes >= item.startMinutesFromMidnight &&
            currentMinutes < item.endMinutesFromMidnight
        }

        let upcomingClasses = data.items.filter { item in
            item.startMinutesFromMidnight > currentMinutes
        }

        let nextClass = upcomingClasses.first

        return CurriculumEntry(
            date: now,
            items: activeItems.isEmpty ? data.items : activeItems,
            allItems: data.items,
            currentClass: currentClass,
            nextClass: nextClass,
            semesterName: data.semesterName
        )
    }

    private func timeToDate(hour: Int, minute: Int) -> Date? {
        let calendar = Calendar.current
        let now = Date()
        var components = calendar.dateComponents([.year, .month, .day], from: now)
        components.hour = hour
        components.minute = minute
        components.second = 0
        return calendar.date(from: components)
    }
}

// MARK: - Timeline Entry

struct CurriculumEntry: TimelineEntry {
    let date: Date
    /// Active or all today's courses.
    let items: [WidgetScheduleItem]
    /// All today's courses (for display).
    let allItems: [WidgetScheduleItem]
    /// Currently in-progress class (if any).
    let currentClass: WidgetScheduleItem?
    /// Next upcoming class (if any).
    let nextClass: WidgetScheduleItem?
    /// Semester name for display.
    let semesterName: String

    static let placeholder: CurriculumEntry = {
        let sampleItems: [WidgetScheduleItem] = [
            WidgetScheduleItem(
                id: UUID(),
                courseName: "高等数学",
                instructor: "张教授",
                location: "A-301",
                colorHex: "#60A5FA",
                weekday: 1,
                startHour: 8,
                startMinute: 0,
                endHour: 9,
                endMinute: 35,
                weekType: "all",
                startWeek: 1,
                endWeek: 16
            ),
            WidgetScheduleItem(
                id: UUID(),
                courseName: "大学英语",
                instructor: "李老师",
                location: "外语楼-205",
                colorHex: "#F87171",
                weekday: 1,
                startHour: 10,
                startMinute: 0,
                endHour: 11,
                endMinute: 35,
                weekType: "all",
                startWeek: 1,
                endWeek: 16
            ),
            WidgetScheduleItem(
                id: UUID(),
                courseName: "大学物理",
                instructor: "王教授",
                location: "理科楼-102",
                colorHex: "#34D399",
                weekday: 1,
                startHour: 14,
                startMinute: 0,
                endHour: 15,
                endMinute: 35,
                weekType: "all",
                startWeek: 1,
                endWeek: 16
            ),
        ]
        return CurriculumEntry(
            date: Date(),
            items: sampleItems,
            allItems: sampleItems,
            currentClass: nil,
            nextClass: sampleItems.first,
            semesterName: "2025-2026 秋季学期"
        )
    }()
}

// MARK: - Widget Definition

@main
struct CurriculumWidgetBundle: WidgetBundle {
    var body: some Widget {
        CurriculumSmallWidget()
        CurriculumMediumWidget()
        CurriculumLargeWidget()
        NextClassLiveActivity()
    }
}

// MARK: - Small Widget (2x2)

struct CurriculumSmallWidget: Widget {
    let kind: String = "CurriculumSmallWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CurriculumTimelineProvider()) { entry in
            SmallWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    WidgetTheme.Colors.background
                }
        }
        .configurationDisplayName("今日课程")
        .description("查看今日课程列表")
        .supportedFamilies([.systemSmall])
    }
}

// MARK: - Medium Widget (4x2)

struct CurriculumMediumWidget: Widget {
    let kind: String = "CurriculumMediumWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CurriculumTimelineProvider()) { entry in
            MediumWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    WidgetTheme.Colors.background
                }
        }
        .configurationDisplayName("今日课程时间轴")
        .description("今日课程时间轴视图")
        .supportedFamilies([.systemMedium])
    }
}

// MARK: - Large Widget (4x4)

struct CurriculumLargeWidget: Widget {
    let kind: String = "CurriculumLargeWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CurriculumTimelineProvider()) { entry in
            LargeWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    WidgetTheme.Colors.background
                }
        }
        .configurationDisplayName("今日完整课表")
        .description("显示今日全部课程详情")
        .supportedFamilies([.systemLarge])
    }
}

// MARK: - Small Widget View

struct SmallWidgetView: View {
    let entry: CurriculumEntry

    var body: some View {
        VStack(alignment: .leading, spacing: WidgetTheme.Spacing.xs) {
            header

            if entry.items.isEmpty {
                emptyState
            } else {
                courseList
            }
        }
        .padding(WidgetTheme.Spacing.md)
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Text("今日课程")
                .font(WidgetTheme.Typography.badge())
                .foregroundStyle(WidgetTheme.Colors.accent)

            Spacer()

            Text(entry.date, style: .date)
                .font(WidgetTheme.Typography.badge())
                .foregroundStyle(WidgetTheme.Colors.textSecondary)
        }
    }

    // MARK: - Course List

    private var courseList: some View {
        VStack(alignment: .leading, spacing: WidgetTheme.Spacing.xs) {
            ForEach(Array(entry.items.prefix(4))) { item in
                widgetLink(destination: .schedule, item: item) {
                    courseRow(item: item)
                }
            }
        }
    }

    private func courseRow(item: WidgetScheduleItem) -> some View {
        HStack(spacing: WidgetTheme.Spacing.xs) {
            // Color indicator bar
            RoundedRectangle(cornerRadius: 1.5)
                .fill(Color(hex: item.colorHex))
                .frame(width: 3, height: 20)

            VStack(alignment: .leading, spacing: 1) {
                Text(item.courseName)
                    .font(WidgetTheme.Typography.badge())
                    .foregroundStyle(WidgetTheme.Colors.textPrimary)
                    .lineLimit(1)

                Text("\(item.startTimeFormatted) - \(item.endTimeFormatted)")
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(WidgetTheme.Colors.textSecondary)
            }

            Spacer()
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: WidgetTheme.Spacing.xs) {
            Spacer()
            Text("今天没有课程")
                .font(WidgetTheme.Typography.body())
                .foregroundStyle(WidgetTheme.Colors.textSecondary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Medium Widget View

struct MediumWidgetView: View {
    let entry: CurriculumEntry

    var body: some View {
        HStack(spacing: 0) {
            // Left side: course list
            VStack(alignment: .leading, spacing: WidgetTheme.Spacing.xs) {
                header

                if entry.items.isEmpty {
                    Spacer()
                    Text("今天没有课程")
                        .font(WidgetTheme.Typography.body())
                        .foregroundStyle(WidgetTheme.Colors.textSecondary)
                    Spacer()
                } else {
                    ForEach(Array(entry.items.prefix(4))) { item in
                        widgetLink(destination: .schedule, item: item) {
                            mediumCourseRow(item: item)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(WidgetTheme.Spacing.md)

            // Right side: next class highlight
            if let nextClass = entry.nextClass ?? entry.currentClass {
                nextClassHighlight(item: nextClass)
            } else if !entry.items.isEmpty {
                // Show first class as highlight if no next/current
                nextClassHighlight(item: entry.items[0])
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Text("今日课程")
                .font(WidgetTheme.Typography.badge())
                .foregroundStyle(WidgetTheme.Colors.accent)

            Spacer()

            Text(entry.date, style: .date)
                .font(WidgetTheme.Typography.badge())
                .foregroundStyle(WidgetTheme.Colors.textSecondary)
        }
    }

    // MARK: - Course Row

    private func mediumCourseRow(item: WidgetScheduleItem) -> some View {
        HStack(spacing: WidgetTheme.Spacing.xs) {
            RoundedRectangle(cornerRadius: 1.5)
                .fill(Color(hex: item.colorHex))
                .frame(width: 3, height: 24)

            VStack(alignment: .leading, spacing: 1) {
                Text(item.courseName)
                    .font(WidgetTheme.Typography.badge())
                    .foregroundStyle(WidgetTheme.Colors.textPrimary)
                    .lineLimit(1)

                HStack(spacing: WidgetTheme.Spacing.xs) {
                    Text("\(item.startTimeFormatted)-\(item.endTimeFormatted)")
                    if !item.location.isEmpty {
                        Text(item.location)
                    }
                }
                .font(.system(.caption2, design: .monospaced))
                .foregroundStyle(WidgetTheme.Colors.textSecondary)
            }
            Spacer()
        }
    }

    // MARK: - Next Class Highlight

    private func nextClassHighlight(item: WidgetScheduleItem) -> some View {
        widgetLink(destination: .schedule, item: item) {
            VStack(alignment: .leading, spacing: WidgetTheme.Spacing.xs) {
                Text(entry.currentClass != nil ? "正在上课" : "下一节课")
                    .font(WidgetTheme.Typography.badge())
                    .foregroundStyle(WidgetTheme.Colors.accent)

                Text(item.courseName)
                    .font(WidgetTheme.Typography.cardTitle())
                    .foregroundStyle(WidgetTheme.Colors.textPrimary)
                    .lineLimit(1)

                if !item.location.isEmpty {
                    Label(item.location, systemImage: "location.fill")
                        .font(WidgetTheme.Typography.caption())
                        .foregroundStyle(WidgetTheme.Colors.textSecondary)
                        .lineLimit(1)
                }

                Text("\(item.startTimeFormatted) - \(item.endTimeFormatted)")
                    .font(WidgetTheme.Typography.caption())
                    .foregroundStyle(WidgetTheme.Colors.textSecondary)

                Spacer()
            }
            .padding(WidgetTheme.Spacing.md)
            .frame(maxWidth: .infinity)
            .background(
                WidgetChamferedCornerShape(corners: .all)
                    .fill(Color(hex: item.colorHex).opacity(0.15))
            )
            .overlay(
                WidgetChamferedCornerShape(corners: .all)
                    .stroke(Color(hex: item.colorHex).opacity(0.3), lineWidth: 1)
            )
        }
    }
}

// MARK: - Large Widget View (4x4)

struct LargeWidgetView: View {
    let entry: CurriculumEntry

    var body: some View {
        VStack(alignment: .leading, spacing: WidgetTheme.Spacing.sm) {
            header

            if entry.allItems.isEmpty {
                emptyState
            } else {
                courseList
            }
        }
        .padding(WidgetTheme.Spacing.md)
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("今日课程")
                    .font(WidgetTheme.Typography.badge())
                    .foregroundStyle(WidgetTheme.Colors.accent)

                Text(entry.semesterName)
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(WidgetTheme.Colors.textSecondary)
                    .lineLimit(1)
            }

            Spacer()

            Text(entry.date, style: .date)
                .font(WidgetTheme.Typography.badge())
                .foregroundStyle(WidgetTheme.Colors.textSecondary)
        }
    }

    // MARK: - Course List

    private var courseList: some View {
        VStack(alignment: .leading, spacing: WidgetTheme.Spacing.xs) {
            ForEach(Array(entry.allItems.prefix(6))) { item in
                widgetLink(destination: .schedule, item: item) {
                    largeCourseRow(item: item)
                }
            }
        }
    }

    private func largeCourseRow(item: WidgetScheduleItem) -> some View {
        HStack(spacing: WidgetTheme.Spacing.sm) {
            // Color indicator bar
            RoundedRectangle(cornerRadius: 1.5)
                .fill(Color(hex: item.colorHex))
                .frame(width: 3, height: 28)

            // Time column
            VStack(alignment: .trailing, spacing: 1) {
                Text(item.startTimeFormatted)
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(WidgetTheme.Colors.textPrimary)
                Text(item.endTimeFormatted)
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(WidgetTheme.Colors.textSecondary)
            }
            .frame(width: 36, alignment: .trailing)

            // Course info column
            VStack(alignment: .leading, spacing: 1) {
                Text(item.courseName)
                    .font(WidgetTheme.Typography.badge())
                    .foregroundStyle(WidgetTheme.Colors.textPrimary)
                    .lineLimit(1)

                HStack(spacing: WidgetTheme.Spacing.xs) {
                    if !item.location.isEmpty {
                        Label(item.location, systemImage: "location.fill")
                            .lineLimit(1)
                    }
                    if !item.instructor.isEmpty {
                        Text(item.instructor)
                            .lineLimit(1)
                    }
                }
                .font(.system(.caption2, design: .monospaced))
                .foregroundStyle(WidgetTheme.Colors.textSecondary)
            }

            Spacer()

            // Status indicator for current/next class
            if let currentClass = entry.currentClass, currentClass.id == item.id {
                Text("上课中")
                    .font(.system(.caption2, design: .monospaced).weight(.bold))
                    .foregroundStyle(Color(hex: item.colorHex))
            } else if let nextClass = entry.nextClass, nextClass.id == item.id {
                Text("即将开始")
                    .font(.system(.caption2, design: .monospaced).weight(.bold))
                    .foregroundStyle(WidgetTheme.Colors.accent)
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: WidgetTheme.Spacing.sm) {
            Spacer()
            Image(systemName: "sun.max.fill")
                .font(.system(size: 28))
                .foregroundStyle(WidgetTheme.Colors.textSecondary)
            Text("今天没有课程")
                .font(WidgetTheme.Typography.body())
                .foregroundStyle(WidgetTheme.Colors.textSecondary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Widget Link Helper

/// Destination enum for deep links from widget.
enum WidgetDeepLink: String {
    case schedule
    case course
}

/// Creates a widget link that navigates to the schedule tab.
///
/// Uses `Link` to open a deep link URL when the widget entry is tapped.
/// The URL is constructed from the `WidgetDeepLink` enum's raw value.
@ViewBuilder
private func widgetLink<Label: View>(
    destination: WidgetDeepLink,
    item: WidgetScheduleItem,
    @ViewBuilder label: () -> Label
) -> some View {
    if let url = URL(string: "curriculumaki://\(destination.rawValue)") {
        Link(destination: url, label: label)
    }
}

// MARK: - Previews

#Preview("Small Widget", as: .systemSmall) {
    CurriculumSmallWidget()
} timeline: {
    CurriculumEntry.placeholder
}

#Preview("Medium Widget", as: .systemMedium) {
    CurriculumMediumWidget()
} timeline: {
    CurriculumEntry.placeholder
}

#Preview("Large Widget", as: .systemLarge) {
    CurriculumLargeWidget()
} timeline: {
    CurriculumEntry.placeholder
}
