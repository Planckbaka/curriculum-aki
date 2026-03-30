import Foundation
import SwiftData

@Model
final class Semester {
    var id: UUID
    var name: String
    var startDate: Date
    var endDate: Date
    var totalWeeks: Int
    var isCurrent: Bool

    @Relationship(deleteRule: .cascade, inverse: \Course.semester)
    var courses: [Course]

    init(
        name: String,
        startDate: Date,
        endDate: Date,
        totalWeeks: Int = 16,
        isCurrent: Bool = false
    ) {
        self.id = UUID()
        self.name = name
        self.startDate = startDate
        self.endDate = endDate
        self.totalWeeks = totalWeeks
        self.isCurrent = isCurrent
        self.courses = []
    }
}

// MARK: - Validation

extension Semester {
    var isValid: Bool {
        guard startDate < endDate else { return false }
        guard totalWeeks > 0 else { return false }
        return true
    }
}
