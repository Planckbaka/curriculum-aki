import SwiftUI

/// A single course block displayed in the schedule grid.
struct CourseBlockView: View {
    let item: ScheduleItem
    let attendanceStatus: AttendanceStatus?
    let onTap: () -> Void
    let onLongPress: () -> Void

    private var courseName: String {
        item.course?.name ?? "未知课程"
    }

    private var location: String {
        item.course?.location ?? ""
    }

    private var instructor: String {
        item.course?.instructor ?? ""
    }

    var body: some View {
        Button(action: {
            HapticManager.shared.buttonTap()
            onTap()
        }) {
            VStack(alignment: .leading, spacing: 2) {
                Text(courseName)
                    .font(AppTheme.Typography.badge())
                    .foregroundStyle(AppTheme.Colors.textPrimary)
                    .lineLimit(2)

                if !location.isEmpty {
                    Label(location, systemImage: "location.fill")
                        .font(AppTheme.Typography.badge())
                        .foregroundStyle(AppTheme.Colors.textPrimary.opacity(0.85))
                        .lineLimit(1)
                }

                if !instructor.isEmpty {
                    Label(instructor, systemImage: "person.fill")
                        .font(AppTheme.Typography.badge())
                        .foregroundStyle(AppTheme.Colors.textPrimary.opacity(0.85))
                        .lineLimit(1)
                }

                if item.weekType != .all {
                    Text(item.weekType.displayName)
                        .font(AppTheme.Typography.badge())
                        .foregroundStyle(AppTheme.Colors.textPrimary.opacity(0.7))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, AppTheme.Spacing.xs)
            .padding(.vertical, AppTheme.Spacing.xs)
            .background(Color(hex: item.course?.colorHex ?? AppConstants.defaultColorHex))
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sharp))
            .overlay(alignment: .topTrailing) {
                if let status = attendanceStatus {
                    attendanceBadge(status)
                }
            }
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            LongPressGesture().onEnded { _ in
                HapticManager.shared.cardLongPress()
                onLongPress()
            }
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityHint("点击查看详情")
    }

    private var accessibilityText: String {
        var parts = [courseName]
        if !location.isEmpty { parts.append(location) }
        if !instructor.isEmpty { parts.append(instructor) }
        if item.weekType != .all { parts.append(item.weekType.displayName) }
        if let status = attendanceStatus { parts.append(status.displayName) }
        return parts.joined(separator: ", ")
    }

    private func attendanceBadge(_ status: AttendanceStatus) -> some View {
        Image(systemName: status.systemImage)
            .font(.system(size: 8))
            .foregroundStyle(.white)
            .padding(3)
            .background(Color(hex: status.colorHex))
            .clipShape(Circle())
            .padding(2)
    }
}

#Preview("Course Block") {
    let course = Course(name: "高等数学", instructor: "张教授", location: "A-301")
    let item = ScheduleItem(weekday: 1, startHour: 8, endHour: 9, endMinute: 35)
    item.course = course
    return CourseBlockView(item: item, attendanceStatus: nil, onTap: {}, onLongPress: {})
        .frame(width: 60, height: 80)
        .padding()
}

#Preview("Course Block with Attendance") {
    let course = Course(name: "高等数学", instructor: "张教授", location: "A-301")
    let item = ScheduleItem(weekday: 1, startHour: 8, endHour: 9, endMinute: 35)
    item.course = course
    return CourseBlockView(item: item, attendanceStatus: .present, onTap: {}, onLongPress: {})
        .frame(width: 60, height: 80)
        .padding()
}
