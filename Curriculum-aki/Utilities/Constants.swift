import Foundation

/// App-wide constants for the Curriculum app.
enum AppConstants {
    /// OSLog subsystem identifier (reverse-DNS style, matches bundle ID).
    static let subsystem = "linmeiq.Curriculum-aki"

    /// Default color hex for new courses.
    static let defaultColorHex = "#4A90D9"

    /// Default total weeks for a new semester.
    static let defaultSemesterWeeks = 16

    /// Supported course time period range (8:00 - 21:00).
    static let earliestHour = 8
    static let latestHour = 21
}
