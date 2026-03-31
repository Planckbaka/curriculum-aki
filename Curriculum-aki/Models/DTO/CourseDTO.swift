import Foundation

/// Data transfer object for `Course`, decoupled from SwiftData.
struct CourseDTO: Codable, Sendable, Equatable {
    var name: String
    var instructor: String
    var location: String
    var colorHex: String
    var scheduleItems: [ScheduleItemDTO]
}

// MARK: - Model <-> DTO Mapping

extension CourseDTO {
    /// Create a DTO from a SwiftData `Course` model (including its schedule items).
    init(from model: Course) {
        self.name = model.name
        self.instructor = model.instructor
        self.location = model.location
        self.colorHex = model.colorHex
        self.scheduleItems = model.scheduleItems.map { ScheduleItemDTO(from: $0) }
    }

    /// Convert DTO to a new SwiftData `Course` model with schedule items attached.
    /// The `semester` relationship must be set by the caller after creation.
    func toModel() -> Course {
        let course = Course(
            name: name,
            instructor: instructor,
            location: location,
            colorHex: colorHex
        )
        let items = scheduleItems.map { $0.toModel() }
        items.forEach { $0.course = course }
        course.scheduleItems = items
        return course
    }
}
