import Foundation

/// App-wide constants for the Curriculum app.
enum AppConstants {
    /// OSLog subsystem identifier (reverse-DNS style, matches bundle ID).
    static let subsystem = "linmeiq.Curriculum-aki"

    /// Default color hex for new courses.
    static let defaultColorHex = "#60A5FA"

    /// Default total weeks for a new semester.
    static let defaultSemesterWeeks = 16

    /// Supported course time period range (8:00 - 21:00).
    static let earliestHour = 8
    static let latestHour = 21

    /// Deep link URL scheme for widget navigation.
    static let deepLinkScheme = "curriculumaki://"

    /// Available notification reminder lead times (minutes before class).
    static let reminderOptions = [5, 10, 15, 30]

    /// Default notification reminder lead time in minutes.
    static let defaultReminderMinutes = 10

    /// UserDefaults keys for notification settings.
    enum NotificationKeys {
        static let enabled = "notification_enabled"
        static let reminderMinutes = "reminder_minutes"
        static let attendanceReminderEnabled = "attendance_reminder_enabled"
    }

    /// Notification category and action identifiers for attendance reminders.
    enum AttendanceNotification {
        static let categoryIdentifier = "ATTENDANCE_CATEGORY"
        static let presentAction = "ATTENDANCE_PRESENT"
        static let absentAction = "ATTENDANCE_ABSENT"
        static let lateAction = "ATTENDANCE_LATE"
        /// Minutes after class ends before sending attendance reminder.
        static let reminderDelayMinutes = 15
    }
}
