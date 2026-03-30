import Foundation
import SwiftData

@Model
final class Course {
    var id: UUID
    var name: String
    var instructor: String
    var location: String
    var colorHex: String
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .cascade, inverse: \ScheduleItem.course)
    var scheduleItems: [ScheduleItem]

    var semester: Semester?

    init(
        name: String,
        instructor: String = "",
        location: String = "",
        colorHex: String = "#4A90D9"
    ) {
        self.id = UUID()
        self.name = name
        self.instructor = instructor
        self.location = location
        self.colorHex = colorHex
        self.createdAt = Date()
        self.updatedAt = Date()
        self.scheduleItems = []
    }
}

// MARK: - Validation

extension Course {
    var isValid: Bool {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { return false }
        guard colorHex.hasPrefix("#") && colorHex.count == 7 else { return false }
        let hexChars = CharacterSet(charactersIn: "0123456789ABCDEFabcdef")
        let hexPart = colorHex.dropFirst()
        return hexPart.unicodeScalars.allSatisfy { hexChars.contains($0) }
    }
}
