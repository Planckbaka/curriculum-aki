import Foundation

/// Constants for App Group shared data access between the main app and widget extension.
enum AppGroupConstants {
    /// The App Group identifier used for sharing data via UserDefaults and file access.
    static let groupIdentifier = "group.linmeiq.Curriculum-aki"

    /// UserDefaults suite name for shared preferences.
    static var sharedDefaults: UserDefaults {
        guard let defaults = UserDefaults(suiteName: groupIdentifier) else {
            fatalError("Failed to create UserDefaults with suite: \(groupIdentifier)")
        }
        return defaults
    }

    // MARK: - Shared Data Keys

    enum Keys {
        /// Key for storing today's course data as JSON in shared UserDefaults.
        static let todayCourses = "todayCourses"

        /// Key for the current semester's start date (time interval since 1970).
        static let semesterStartDate = "semesterStartDate"

        /// Key for the current semester's total weeks.
        static let semesterTotalWeeks = "semesterTotalWeeks"

        /// Key for the current week number.
        static let currentWeekNumber = "currentWeekNumber"
    }
}
