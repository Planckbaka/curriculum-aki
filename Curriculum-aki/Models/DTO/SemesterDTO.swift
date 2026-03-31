import Foundation

/// Data transfer object for `Semester`, decoupled from SwiftData.
struct SemesterDTO: Codable, Sendable, Equatable {
    var name: String
    var startDate: Date
    var endDate: Date
    var totalWeeks: Int
    var isCurrent: Bool
    var courses: [CourseDTO]
}

// MARK: - Model <-> DTO Mapping

extension SemesterDTO {
    /// Create a DTO from a SwiftData `Semester` model (including courses and schedule items).
    init(from model: Semester) {
        self.name = model.name
        self.startDate = model.startDate
        self.endDate = model.endDate
        self.totalWeeks = model.totalWeeks
        self.isCurrent = model.isCurrent
        self.courses = model.courses.map { CourseDTO(from: $0) }
    }

    /// Convert DTO to a new SwiftData `Semester` model with courses and schedule items.
    /// Callers must insert the returned model into a `ModelContext`.
    func toModel() -> Semester {
        let semester = Semester(
            name: name,
            startDate: startDate,
            endDate: endDate,
            totalWeeks: totalWeeks,
            isCurrent: isCurrent
        )
        let courseModels = courses.map { $0.toModel() }
        courseModels.forEach { $0.semester = semester }
        semester.courses = courseModels
        return semester
    }
}
