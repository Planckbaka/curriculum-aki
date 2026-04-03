import Foundation
import SwiftData

@Model
final class Exam {
    var id: UUID
    var name: String
    var examDate: Date
    var startHour: Int
    var startMinute: Int
    var endHour: Int
    var endMinute: Int
    var location: String
    var seatNumber: String
    var notes: String
    var createdAt: Date

    var course: Course?

    init(
        name: String,
        examDate: Date,
        startHour: Int,
        startMinute: Int = 0,
        endHour: Int,
        endMinute: Int = 0,
        location: String = "",
        seatNumber: String = "",
        notes: String = "",
        course: Course? = nil
    ) {
        self.id = UUID()
        self.name = name
        self.examDate = examDate
        self.startHour = startHour
        self.startMinute = startMinute
        self.endHour = endHour
        self.endMinute = endMinute
        self.location = location
        self.seatNumber = seatNumber
        self.notes = notes
        self.createdAt = Date()
        self.course = course
    }
}

// MARK: - Validation

extension Exam {
    var isValid: Bool {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { return false }
        guard startHour >= 0 && startHour <= 23 else { return false }
        guard endHour >= 0 && endHour <= 23 else { return false }
        guard startMinute >= 0 && startMinute <= 59 else { return false }
        guard endMinute >= 0 && endMinute <= 59 else { return false }
        let startTotal = startHour * 60 + startMinute
        let endTotal = endHour * 60 + endMinute
        guard startTotal < endTotal else { return false }
        return true
    }
}

// MARK: - Countdown

extension Exam {
    /// Number of calendar days from today until the exam date.
    /// Returns 0 if the exam is today, negative if the exam is in the past.
    var daysUntil: Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let examDay = calendar.startOfDay(for: examDate)
        let components = calendar.dateComponents([.day], from: today, to: examDay)
        return components.day ?? 0
    }

    /// Whether this exam is in the past (before today).
    var isPast: Bool {
        daysUntil < 0
    }

    /// Human-readable countdown string.
    var countdownText: String {
        let days = daysUntil
        if days < 0 {
            return "已结束"
        } else if days == 0 {
            return "今天"
        } else if days == 1 {
            return "明天"
        } else {
            return "\(days) 天后"
        }
    }

    /// Time range formatted as "HH:mm-HH:mm".
    var timeRangeText: String {
        String(format: "%d:%02d-%d:%02d", startHour, startMinute, endHour, endMinute)
    }
}
