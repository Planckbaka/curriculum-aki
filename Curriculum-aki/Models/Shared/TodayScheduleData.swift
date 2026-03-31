import Foundation

/// A lightweight, Codable representation of a schedule item for sharing
/// between the main app and widget extension via App Group UserDefaults.
///
/// This type decouples the widget from SwiftData models, avoiding
/// model-level dependencies in the extension target.
struct SharedScheduleItem: Codable, Identifiable, Sendable, Equatable {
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

    /// Format the start time as "HH:mm".
    var startTimeFormatted: String {
        String(format: "%02d:%02d", startHour, startMinute)
    }

    /// Format the end time as "HH:mm".
    var endTimeFormatted: String {
        String(format: "%02d:%02d", endHour, endMinute)
    }

    /// Start time in total minutes from midnight.
    var startMinutesFromMidnight: Int {
        startHour * 60 + startMinute
    }

    /// End time in total minutes from midnight.
    var endMinutesFromMidnight: Int {
        endHour * 60 + endMinute
    }
}

/// Container for all today's schedule data shared with the widget.
struct TodayScheduleData: Codable, Sendable {
    /// Today's courses sorted by start time.
    let items: [SharedScheduleItem]

    /// The current semester name (for display).
    let semesterName: String

    /// The date this data was generated (ISO 8601 string).
    let generatedAt: String

    /// Create from a list of SharedScheduleItem.
    init(items: [SharedScheduleItem], semesterName: String = "") {
        self.items = items.sorted { $0.startMinutesFromMidnight < $1.startMinutesFromMidnight }
        self.semesterName = semesterName
        self.generatedAt = ISO8601DateFormatter().string(from: Date())
    }

    /// Encode to JSON data for storage in shared UserDefaults.
    func encode() throws -> Data {
        let encoder = JSONEncoder()
        return try encoder.encode(self)
    }

    /// Decode from JSON data.
    static func decode(from data: Data) throws -> TodayScheduleData {
        let decoder = JSONDecoder()
        return try decoder.decode(TodayScheduleData.self, from: data)
    }
}
