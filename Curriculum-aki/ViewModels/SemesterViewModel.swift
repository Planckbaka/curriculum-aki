import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class SemesterViewModel {
    // MARK: - State
    var name = ""
    var startDate = Date()
    var endDate = Date().addingTimeInterval(16 * 7 * 24 * 3600)
    var totalWeeks = AppConstants.defaultSemesterWeeks
    var isCurrent = true

    var errorMessage: String?

    // MARK: - Form Validation

    var isFormValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        startDate < endDate &&
        totalWeeks > 0
    }

    // MARK: - Methods

    func resetForm() {
        name = ""
        startDate = Date()
        endDate = Date().addingTimeInterval(16 * 7 * 24 * 3600)
        totalWeeks = AppConstants.defaultSemesterWeeks
        isCurrent = true
        errorMessage = nil
    }

    func populate(from semester: Semester) {
        name = semester.name
        startDate = semester.startDate
        endDate = semester.endDate
        totalWeeks = semester.totalWeeks
        isCurrent = semester.isCurrent
    }

    /// Save a new semester.
    func saveSemester(context: ModelContext) throws {
        guard isFormValid else {
            throw AppError.validation("请填写完整的学期信息")
        }

        // If this is current, unset other current semesters
        if isCurrent {
            unsetCurrentSemesters(context: context)
        }

        let semester = Semester(
            name: name.trimmingCharacters(in: .whitespaces),
            startDate: startDate,
            endDate: endDate,
            totalWeeks: totalWeeks,
            isCurrent: isCurrent
        )
        context.insert(semester)
        try context.save()
    }

    /// Update an existing semester.
    func updateSemester(_ semester: Semester, context: ModelContext) throws {
        guard isFormValid else {
            throw AppError.validation("请填写完整的学期信息")
        }

        if isCurrent && !semester.isCurrent {
            unsetCurrentSemesters(context: context)
        }

        semester.name = name.trimmingCharacters(in: .whitespaces)
        semester.startDate = startDate
        semester.endDate = endDate
        semester.totalWeeks = totalWeeks
        semester.isCurrent = isCurrent
        try context.save()
    }

    /// Set a semester as current, unsetting others.
    func setCurrentSemester(_ semester: Semester, context: ModelContext) throws {
        unsetCurrentSemesters(context: context)
        semester.isCurrent = true
        try context.save()
    }

    /// Delete a semester.
    func deleteSemester(_ semester: Semester, context: ModelContext) {
        context.delete(semester)
    }

    // MARK: - Private

    private func unsetCurrentSemesters(context: ModelContext) {
        let descriptor = FetchDescriptor<Semester>(
            predicate: #Predicate { $0.isCurrent == true }
        )
        if let currentSemesters = try? context.fetch(descriptor) {
            for semester in currentSemesters {
                semester.isCurrent = false
            }
        }
    }
}
