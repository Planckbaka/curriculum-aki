import Foundation

extension Date {
    /// ISO 8601 weekday: 1 = Monday ... 7 = Sunday.
    /// This matches our Weekday enum convention.
    var isoWeekday: Int {
        Calendar.current.component(.weekday, from: self)
    }

    /// Returns the Monday-based weekday (1=Mon ... 7=Sun).
    /// Calendar.component(.weekday) returns 1=Sun, so we convert.
    var mondayBasedWeekday: Int {
        let cal = Calendar.current.component(.weekday, from: self)
        // Calendar: 1=Sun, 2=Mon, 3=Tue ... 7=Sat
        // We want:  1=Mon, 2=Tue, ... 6=Sat, 7=Sun
        return cal == 1 ? 7 : cal - 1
    }

    /// Check if this date is today.
    var isToday: Bool {
        Calendar.current.isDateInToday(self)
    }

    /// Start of day (00:00:00).
    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }

    /// The hour component (0-23).
    var hour: Int {
        Calendar.current.component(.hour, from: self)
    }

    /// The minute component (0-59).
    var minute: Int {
        Calendar.current.component(.minute, from: self)
    }

    /// Total minutes from midnight (e.g., 8:30 -> 510).
    var minutesFromMidnight: Int {
        hour * 60 + minute
    }

    /// Add days to the date.
    func adding(days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: self) ?? self
    }

    /// Short weekday name (周一, 周二, ...).
    var shortWeekdayName: String {
        // Use mondayBasedWeekday to match our convention
        let wd = mondayBasedWeekday
        return Weekday(rawValue: wd)?.displayName ?? ""
    }

    /// Calculate the week number relative to a semester start date.
    /// Returns nil if this date is before the semester start.
    func weekNumber(since semesterStart: Date) -> Int? {
        let start = semesterStart.startOfDay
        let current = self.startOfDay
        guard current >= start else { return nil }
        let days = Calendar.current.dateComponents([.day], from: start, to: current).day ?? 0
        return (days / 7) + 1
    }
}
