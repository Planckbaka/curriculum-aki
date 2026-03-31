import SwiftUI

/// Single-day schedule timeline view.
struct DayScheduleView: View {
    let items: [ScheduleItem]
    let date: Date
    let onCourseTap: (ScheduleItem) -> Void

    private let hourHeight: CGFloat = 60
    private let earliestHour = AppConstants.earliestHour
    private let latestHour = AppConstants.latestHour

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            ZStack(alignment: .topLeading) {
                timeLabels
                hourLines
                courseCards
                CurrentTimeIndicatorView()
            }
            .padding(.horizontal, AppTheme.Spacing.lg)
        }
    }

    // MARK: - Time Labels

    private var timeLabels: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(earliestHour..<latestHour, id: \.self) { hour in
                Text(String(format: "%d:00", hour))
                    .font(AppTheme.Typography.badge())
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                    .frame(height: hourHeight, alignment: .top)
            }
        }
        .frame(width: 40)
    }

    // MARK: - Hour Lines

    private var hourLines: some View {
        VStack(spacing: 0) {
            ForEach(earliestHour..<latestHour, id: \.self) { _ in
                Divider()
                    .frame(height: hourHeight)
            }
        }
        .padding(.leading, 48)
    }

    // MARK: - Course Cards

    private var courseCards: some View {
        VStack(spacing: 0) {
            ForEach(sortedItems) { item in
                dayCourseCard(item)
            }
        }
        .padding(.leading, 56)
    }

    private func dayCourseCard(_ item: ScheduleItem) -> some View {
        let yOffset = CGFloat(item.startHour - earliestHour) * hourHeight +
            CGFloat(item.startMinute) / 60.0 * hourHeight
        let duration = CGFloat(
            (item.endHour * 60 + item.endMinute) - (item.startHour * 60 + item.startMinute)
        )
        let height = duration / 60.0 * hourHeight

        return Button {
            HapticManager.shared.buttonTap()
            onCourseTap(item)
        } label: {
            HStack(spacing: AppTheme.Spacing.sm) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color(hex: item.course?.colorHex ?? AppConstants.defaultColorHex))
                    .frame(width: 4)

                VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                    Text(item.course?.name ?? "未知课程")
                        .font(AppTheme.Typography.cardTitle())
                        .foregroundStyle(AppTheme.Colors.textPrimary)
                    Text(timeRangeText(item))
                        .font(AppTheme.Typography.caption())
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                    if let location = item.course?.location, !location.isEmpty {
                        Label(location, systemImage: "location.fill")
                            .font(AppTheme.Typography.badge())
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                    }
                }

                Spacer()
            }
            .padding(AppTheme.Spacing.sm)
            .background(AppTheme.Colors.surface)
            .clipShape(ChamferedCornerShape(cutSize: 6, corners: .all))
            .modifier(AppTheme.Shadows.subtle())
        }
        .buttonStyle(.plain)
        .offset(y: yOffset)
        .frame(height: max(height, 44))
        .transition(AppTheme.Animation.cardTransition())
        .animation(AppTheme.Animation.spring, value: item.id)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText(item))
    }

    // MARK: - Helpers

    private var sortedItems: [ScheduleItem] {
        items.sorted { a, b in
            (a.startHour * 60 + a.startMinute) < (b.startHour * 60 + b.startMinute)
        }
    }

    private func timeRangeText(_ item: ScheduleItem) -> String {
        String(format: "%d:%02d - %d:%02d",
               item.startHour, item.startMinute,
               item.endHour, item.endMinute)
    }

    private func accessibilityText(_ item: ScheduleItem) -> String {
        var parts = [item.course?.name ?? "未知课程"]
        parts.append(timeRangeText(item))
        if let location = item.course?.location, !location.isEmpty {
            parts.append(location)
        }
        return parts.joined(separator: ", ")
    }
}

#Preview("Day Schedule") {
    let course = Course(name: "高等数学", instructor: "张教授", location: "A-301")
    let item = ScheduleItem(weekday: 1, startHour: 8, endHour: 9, endMinute: 35)
    item.course = course
    return DayScheduleView(items: [item], date: Date(), onCourseTap: { _ in })
}
