import SwiftUI
import SwiftData

/// HSR-styled statistics card displaying a single metric.
///
/// Shows an icon, title, value, and optional subtitle in a chamfered-corner card.
struct StatisticsCardView: View {
    let icon: String
    let title: String
    let value: String
    let subtitle: String?
    let glowStyle: HSRGlowStyle

    init(
        icon: String,
        title: String,
        value: String,
        subtitle: String? = nil,
        glowStyle: HSRGlowStyle = .amber
    ) {
        self.icon = icon
        self.title = title
        self.value = value
        self.subtitle = subtitle
        self.glowStyle = glowStyle
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            HStack(spacing: AppTheme.Spacing.xs) {
                Image(systemName: icon)
                    .font(AppTheme.Typography.caption())
                    .foregroundStyle(glowColor)

                Text(title)
                    .font(AppTheme.Typography.caption())
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            }

            Text(value)
                .font(AppTheme.Typography.heroTitle())
                .foregroundStyle(AppTheme.Colors.textPrimary)

            if let subtitle {
                Text(subtitle)
                    .font(AppTheme.Typography.badge())
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppTheme.Spacing.md)
        .background(
            ChamferedCornerShape()
                .fill(AppTheme.Colors.surface)
        )
        .shadow(color: glowColor.opacity(0.4), radius: 6, x: 0, y: 0)
        .shadow(color: glowColor.opacity(0.15), radius: 16, x: 0, y: 0)
        .overlay(
            ChamferedCornerShape()
                .stroke(glowColor.opacity(0.3), lineWidth: 1)
        )
        .clipShape(ChamferedCornerShape())
    }

    private var glowColor: Color {
        switch glowStyle {
        case .amber: AppTheme.Colors.accent
        case .violet: AppTheme.Colors.secondary
        case .cyan: AppTheme.Colors.tertiary
        }
    }
}

// MARK: - Statistics Panel View

/// Full statistics panel displaying weekly course stats, free slots, and semester progress.
struct StatisticsPanelView: View {
    @State private var viewModel = StatisticsViewModel()

    @Query(sort: \ScheduleItem.weekday)
    private var allScheduleItems: [ScheduleItem]

    @Query(filter: #Predicate<Semester> { $0.isCurrent == true })
    private var currentSemesters: [Semester]

    @Query(sort: \Attendance.date)
    private var allAttendances: [Attendance]

    private var currentSemester: Semester? {
        currentSemesters.first
    }

    var body: some View {
        statisticsContent
            .onAppear {
                computeStatistics()
            }
            .onChange(of: allScheduleItems.count) {
                computeStatistics()
            }
            .onChange(of: allAttendances.count) {
                computeStatistics()
            }
    }
}

// MARK: - Content

extension StatisticsPanelView {
    private var statisticsContent: some View {
        ScrollView {
            VStack(spacing: AppTheme.Spacing.lg) {
            overviewCards

            attendanceOverviewCard

            semesterProgressSection

            attendanceByCourseSection

            freeSlotsSection
        }
        .padding(.horizontal, AppTheme.Spacing.lg)
        .padding(.vertical, AppTheme.Spacing.md)
    }
    .background(AppTheme.Colors.background)
    }

    private var overviewCards: some View {
        VStack(spacing: AppTheme.Spacing.md) {
            HStack(spacing: AppTheme.Spacing.md) {
                StatisticsCardView(
                    icon: "book.fill",
                    title: "本周课程数",
                    value: "\(viewModel.weeklyCourseCount)",
                    subtitle: "门",
                    glowStyle: .amber
                )

                StatisticsCardView(
                    icon: "clock.fill",
                    title: "本周课时",
                    value: String(format: "%.1f", viewModel.weeklyHours),
                    subtitle: "小时",
                    glowStyle: .cyan
                )
            }
        }
    }

    private var semesterProgressSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            HStack {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .foregroundStyle(AppTheme.Colors.secondary)
                Text("学期进度")
                    .font(AppTheme.Typography.sectionTitle())
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                Spacer()

                Text(viewModel.currentWeekLabel)
                    .font(AppTheme.Typography.badge())
                    .foregroundStyle(AppTheme.Colors.accent)
            }

            ProgressView(value: viewModel.semesterProgress)
                .tint(AppTheme.Colors.accent)
                .progressViewStyle(.linear)

        }
        .padding(AppTheme.Spacing.md)
        .hsrCard()
    }

    private var attendanceOverviewCard: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            HStack {
                Image(systemName: "checkmark.circle")
                    .foregroundStyle(AppTheme.Colors.success)
                Text("考勤统计")
                    .font(AppTheme.Typography.sectionTitle())
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                Spacer()

                if viewModel.totalAttendanceRecords > 0 {
                    Text(String(format: "%.0f%%", viewModel.overallAttendanceRate * 100))
                        .font(AppTheme.Typography.cardTitle())
                        .foregroundStyle(attendanceRateColor(viewModel.overallAttendanceRate))
                }
            }

            if viewModel.totalAttendanceRecords == 0 {
                Text("暂无考勤记录")
                    .font(AppTheme.Typography.body())
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            } else {
                HStack(spacing: AppTheme.Spacing.md) {
                    attendanceLegendItem(color: AppTheme.Colors.success, label: "已到", count: viewModel.courseAttendanceStats.reduce(0) { $0 + $1.presentCount })
                    attendanceLegendItem(color: AppTheme.Colors.error, label: "缺课", count: viewModel.courseAttendanceStats.reduce(0) { $0 + $1.absentCount })
                    attendanceLegendItem(color: AppTheme.Colors.warning, label: "迟到", count: viewModel.courseAttendanceStats.reduce(0) { $0 + $1.lateCount })
                }
            }
        }
        .padding(AppTheme.Spacing.md)
        .hsrCard()
    }

    private func attendanceLegendItem(color: Color, label: String, count: Int) -> some View {
        VStack(spacing: AppTheme.Spacing.xs) {
            Text("\(count)")
                .font(AppTheme.Typography.cardTitle())
                .foregroundStyle(color)
            Text(label)
                .font(AppTheme.Typography.badge())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var attendanceByCourseSection: some View {
        Group {
            if !viewModel.courseAttendanceStats.isEmpty {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
                    HStack {
                        Image(systemName: "list.bullet.clipboard")
                            .foregroundStyle(AppTheme.Colors.tertiary)
                        Text("各课出勤率")
                            .font(AppTheme.Typography.sectionTitle())
                            .foregroundStyle(AppTheme.Colors.textPrimary)
                    }

                    ForEach(viewModel.courseAttendanceStats) { stats in
                        courseAttendanceRow(stats)
                    }
                }
                .padding(AppTheme.Spacing.md)
                .hsrCard()
            }
        }
    }

    private func courseAttendanceRow(_ stats: StatisticsViewModel.CourseAttendanceStats) -> some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            RoundedRectangle(cornerRadius: 2)
                .fill(Color(hex: stats.colorHex))
                .frame(width: 3, height: 20)

            Text(stats.courseName)
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textPrimary)
                .lineLimit(1)

            Spacer()

            Text(String(format: "%.0f%%", stats.rate * 100))
                .font(AppTheme.Typography.badge())
                .foregroundStyle(attendanceRateColor(stats.rate))

            Text("\(stats.total)次")
                .font(AppTheme.Typography.badge())
                .foregroundStyle(AppTheme.Colors.textSecondary)

            if stats.absentCount > 0 {
                Text("缺\(stats.absentCount)")
                    .font(AppTheme.Typography.badge())
                    .foregroundStyle(AppTheme.Colors.error)
            }
        }
    }

    private func attendanceRateColor(_ rate: Double) -> Color {
        if rate >= 0.9 {
            return AppTheme.Colors.success
        } else if rate >= 0.7 {
            return AppTheme.Colors.warning
        } else {
            return AppTheme.Colors.error
        }
    }

    private var freeSlotsSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            HStack {
                Image(systemName: "sparkle")
                    .foregroundStyle(AppTheme.Colors.tertiary)
                Text("空闲时段")
                    .font(AppTheme.Typography.sectionTitle())
                    .foregroundStyle(AppTheme.Colors.textPrimary)
            }

            if viewModel.freeSlots.isEmpty {
                Text("本周没有空闲时段")
                    .font(AppTheme.Typography.body())
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            } else {
                freeSlotList
            }
        }
        .padding(AppTheme.Spacing.md)
        .hsrCard()
    }

    private var freeSlotList: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            ForEach(viewModel.freeSlots) { slot in
                HStack(spacing: AppTheme.Spacing.sm) {
                    DiamondShape()
                        .fill(AppTheme.Colors.accent)
                        .frame(width: 6, height: 6)

                    Text(slot.weekdayName)
                        .font(AppTheme.Typography.badge())
                        .foregroundStyle(AppTheme.Colors.accent)
                        .frame(width: 36, alignment: .leading)

                    Text(slot.timeRangeText)
                        .font(AppTheme.Typography.caption())
                        .foregroundStyle(AppTheme.Colors.textPrimary)

                    Spacer()
                }
            }
        }
    }
}

// MARK: - Computation

extension StatisticsPanelView {
    private func computeStatistics() {
        let semester = currentSemester
        let currentWeek: Int
        if let semester {
            currentWeek = Date().weekNumber(since: semester.startDate) ?? 1
        } else {
            currentWeek = 1
        }
        viewModel.computeStatistics(
            semester: semester,
            scheduleItems: allScheduleItems,
            currentWeek: currentWeek
        )
        viewModel.computeAttendanceStats(attendances: allAttendances)
    }
}

// MARK: - Preview

#Preview("Statistics Card") {
    HStack {
        StatisticsCardView(
            icon: "book.fill",
            title: "本周课程数",
            value: "5",
            subtitle: "门",
            glowStyle: .amber
        )
        StatisticsCardView(
            icon: "clock.fill",
            title: "本周课时",
            value: "12.0",
            subtitle: "小时",
            glowStyle: .cyan
        )
    }
    .padding()
    .background(AppTheme.Colors.background)
}

#Preview("Statistics Panel") {
    NavigationStack {
        StatisticsPanelView()
            .modelContainer(PreviewData.container)
    }
}
