import Foundation
import SwiftData

/// Attendance status for a course on a given date.
enum AttendanceStatus: String, Codable, CaseIterable, Sendable {
    case present = "present"
    case absent = "absent"
    case late = "late"
    case excused = "excused"

    var displayName: String {
        switch self {
        case .present: "已到"
        case .absent: "缺课"
        case .late: "迟到"
        case .excused: "请假"
        }
    }

    var systemImage: String {
        switch self {
        case .present: "checkmark.circle.fill"
        case .absent: "xmark.circle.fill"
        case .late: "clock.fill"
        case .excused: "note.text"
        }
    }

    /// Color hex for the attendance status badge.
    var colorHex: String {
        switch self {
        case .present: "#34D399"
        case .absent: "#F87171"
        case .late: "#FBBF24"
        case .excused: "#60A5FA"
        }
    }
}

@Model
final class Attendance {
    var id: UUID
    var date: Date
    var status: AttendanceStatus
    var createdAt: Date

    var scheduleItem: ScheduleItem?
    var course: Course?

    init(
        date: Date,
        status: AttendanceStatus,
        scheduleItem: ScheduleItem? = nil,
        course: Course? = nil
    ) {
        self.id = UUID()
        self.date = date
        self.status = status
        self.createdAt = Date()
        self.scheduleItem = scheduleItem
        self.course = course
    }
}
