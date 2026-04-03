import Foundation

/// Lightweight shared models for the widget extension.
///
/// These mirror the main app's shared models for decoding data from
/// the shared App Group UserDefaults container.
enum AppGroup {
    static let groupIdentifier = "group.linmeiq.Curriculum-aki"

    static var sharedDefaults: UserDefaults {
        guard let defaults = UserDefaults(suiteName: groupIdentifier) else {
            fatalError("Failed to create UserDefaults with suite: \(groupIdentifier)")
        }
        return defaults
    }

    enum Keys {
        static let todayCourses = "todayCourses"
        static let semesterStartDate = "semesterStartDate"
        static let semesterTotalWeeks = "semesterTotalWeeks"
        static let currentWeekNumber = "currentWeekNumber"
    }
}

struct WidgetScheduleItem: Codable, Identifiable, Sendable {
    let id: UUID
    let courseName: String
    let instructor: String
    let location: String
    let colorHex: String
    let weekday: Int
    let startHour: Int
    let startMinute: Int
    let endHour: Int
    let endMinute: Int
    let weekType: String
    let startWeek: Int
    let endWeek: Int

    var startTimeFormatted: String {
        String(format: "%02d:%02d", startHour, startMinute)
    }

    var endTimeFormatted: String {
        String(format: "%02d:%02d", endHour, endMinute)
    }

    var startMinutesFromMidnight: Int {
        startHour * 60 + startMinute
    }

    var endMinutesFromMidnight: Int {
        endHour * 60 + endMinute
    }
}

struct WidgetScheduleData: Codable, Sendable {
    let items: [WidgetScheduleItem]
    let semesterName: String
    let generatedAt: String

    static func load() -> WidgetScheduleData? {
        let defaults = AppGroup.sharedDefaults
        guard let data = defaults.data(forKey: AppGroup.Keys.todayCourses) else {
            return nil
        }
        return try? JSONDecoder().decode(WidgetScheduleData.self, from: data)
    }
}
