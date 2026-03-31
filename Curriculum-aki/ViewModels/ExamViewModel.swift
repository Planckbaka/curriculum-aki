import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class ExamViewModel {
    // MARK: - State
    var name = ""
    var examDate = Date()
    var startHour = 8
    var startMinute = 0
    var endHour = 10
    var endMinute = 0
    var location = ""
    var seatNumber = ""
    var notes = ""
    var errorMessage: String?

    // MARK: - Computed

    var isFormValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        startHour >= 0 && startHour <= 23 &&
        endHour >= 0 && endHour <= 23 &&
        (startHour * 60 + startMinute) < (endHour * 60 + endMinute)
    }

    // MARK: - Methods

    func resetForm() {
        name = ""
        examDate = Date()
        startHour = 8
        startMinute = 0
        endHour = 10
        endMinute = 0
        location = ""
        seatNumber = ""
        notes = ""
        errorMessage = nil
    }

    func populate(from exam: Exam) {
        name = exam.name
        examDate = exam.examDate
        startHour = exam.startHour
        startMinute = exam.startMinute
        endHour = exam.endHour
        endMinute = exam.endMinute
        location = exam.location
        seatNumber = exam.seatNumber
        notes = exam.notes
    }

    func saveExam(course: Course?, context: ModelContext) throws {
        guard isFormValid else {
            throw AppError.validation("请填写完整的考试信息")
        }

        let exam = Exam(
            name: name.trimmingCharacters(in: .whitespaces),
            examDate: examDate,
            startHour: startHour,
            startMinute: startMinute,
            endHour: endHour,
            endMinute: endMinute,
            location: location.trimmingCharacters(in: .whitespaces),
            seatNumber: seatNumber.trimmingCharacters(in: .whitespaces),
            notes: notes.trimmingCharacters(in: .whitespaces),
            course: course
        )
        context.insert(exam)
        try context.save()
    }

    func updateExam(_ exam: Exam, context: ModelContext) throws {
        guard isFormValid else {
            throw AppError.validation("请填写完整的考试信息")
        }

        exam.name = name.trimmingCharacters(in: .whitespaces)
        exam.examDate = examDate
        exam.startHour = startHour
        exam.startMinute = startMinute
        exam.endHour = endHour
        exam.endMinute = endMinute
        exam.location = location.trimmingCharacters(in: .whitespaces)
        exam.seatNumber = seatNumber.trimmingCharacters(in: .whitespaces)
        exam.notes = notes.trimmingCharacters(in: .whitespaces)
        try context.save()
    }

    func deleteExam(_ exam: Exam, context: ModelContext) {
        context.delete(exam)
    }
}
