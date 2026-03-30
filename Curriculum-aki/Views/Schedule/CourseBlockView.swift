import SwiftUI

/// A single course block displayed in the schedule grid.
struct CourseBlockView: View {
    let item: ScheduleItem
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
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 2) {
                Text(courseName)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(2)

                if !location.isEmpty {
                    Label(location, systemImage: "location.fill")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.85))
                        .lineLimit(1)
                }

                if !instructor.isEmpty {
                    Label(instructor, systemImage: "person.fill")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.85))
                        .lineLimit(1)
                }

                if item.weekType != .all {
                    Text(item.weekType.displayName)
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.7))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
            .padding(.vertical, 3)
            .background(Color(hex: item.course?.colorHex ?? AppConstants.defaultColorHex))
            .clipShape(RoundedRectangle(cornerRadius: 4))
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            LongPressGesture().onEnded { _ in onLongPress() }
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
        return parts.joined(separator: ", ")
    }
}

#Preview("Course Block") {
    let course = Course(name: "高等数学", instructor: "张教授", location: "A-301")
    let item = ScheduleItem(weekday: 1, startHour: 8, endHour: 9, endMinute: 35)
    item.course = course
    return CourseBlockView(item: item, onTap: {}, onLongPress: {})
        .frame(width: 60, height: 80)
        .padding()
}
