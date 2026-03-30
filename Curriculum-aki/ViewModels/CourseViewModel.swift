import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class CourseViewModel {
    // MARK: - State
    var searchText = ""
    private(set) var isLoading = false
    var errorMessage: String?

    // MARK: - Form State
    var name = ""
    var instructor = ""
    var location = ""
    var colorHex = AppConstants.defaultColorHex

    // Draft schedule items being edited (not yet saved)
    var draftScheduleItems: [DraftScheduleItem] = []

    // Conflict info for UI display
    private(set) var conflictingItems: [ScheduleItem] = []

    // MARK: - Dependencies
    private var modelContext: ModelContext?

    // MARK: - Computed

    var isFormValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var hasConflicts: Bool {
        !conflictingItems.isEmpty
    }

    // MARK: - Methods

    func configure(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func resetForm() {
        name = ""
        instructor = ""
        location = ""
        colorHex = AppConstants.defaultColorHex
        draftScheduleItems = []
        conflictingItems = []
        errorMessage = nil
    }

    func populate(from course: Course) {
        name = course.name
        instructor = course.instructor
        location = course.location
        colorHex = course.colorHex
        draftScheduleItems = course.scheduleItems.map { item in
            DraftScheduleItem(
                id: item.id,
                weekday: item.weekday,
                startHour: item.startHour,
                startMinute: item.startMinute,
                endHour: item.endHour,
                endMinute: item.endMinute,
                weekType: item.weekType,
                startWeek: item.startWeek,
                endWeek: item.endWeek
            )
        }
        conflictingItems = []
    }

    func addDraftItem() {
        let newItem = DraftScheduleItem(
            weekday: 1,
            startHour: 8,
            startMinute: 0,
            endHour: 9,
            endMinute: 35,
            weekType: .all,
            startWeek: 1,
            endWeek: 16
        )
        draftScheduleItems.append(newItem)
    }

    func removeDraftItem(at index: Int) {
        guard draftScheduleItems.indices.contains(index) else { return }
        draftScheduleItems.remove(at: index)
    }

    /// Check conflicts of draft items against existing schedule items.
    func checkConflicts(
        draftIndex: Int,
        existingItems: [ScheduleItem],
        currentWeek: Int
    ) {
        guard draftScheduleItems.indices.contains(draftIndex) else { return }
        let draft = draftScheduleItems[draftIndex]
        let tempItem = draft.toScheduleItem()
        conflictingItems = ConflictDetector.findConflicts(
            candidate: tempItem,
            existing: existingItems,
            currentWeek: currentWeek
        )
    }

    /// Save a new course with its schedule items.
    func saveCourse(semester: Semester?) throws {
        guard isFormValid else {
            throw AppError.validation("课程名称不能为空")
        }
        guard let context = modelContext else {
            throw AppError.validation("数据库未初始化")
        }

        let course = Course(
            name: name.trimmingCharacters(in: .whitespaces),
            instructor: instructor.trimmingCharacters(in: .whitespaces),
            location: location.trimmingCharacters(in: .whitespaces),
            colorHex: colorHex
        )
        course.semester = semester
        context.insert(course)

        for draft in draftScheduleItems {
            let item = draft.toScheduleItem()
            item.course = course
            context.insert(item)
        }

        try context.save()
    }

    /// Update an existing course.
    func updateCourse(_ course: Course) throws {
        guard isFormValid else {
            throw AppError.validation("课程名称不能为空")
        }
        guard let context = modelContext else {
            throw AppError.validation("数据库未初始化")
        }

        course.name = name.trimmingCharacters(in: .whitespaces)
        course.instructor = instructor.trimmingCharacters(in: .whitespaces)
        course.location = location.trimmingCharacters(in: .whitespaces)
        course.colorHex = colorHex
        course.updatedAt = Date()

        // Remove old schedule items
        for oldItem in course.scheduleItems {
            context.delete(oldItem)
        }

        // Add new schedule items
        for draft in draftScheduleItems {
            let item = draft.toScheduleItem()
            item.course = course
            context.insert(item)
        }

        try context.save()
    }

    /// Delete a course.
    func deleteCourse(_ course: Course, context: ModelContext) {
        context.delete(course)
    }
}

// MARK: - DraftScheduleItem

struct DraftScheduleItem: Identifiable, Equatable {
    let id: UUID
    var weekday: Int
    var startHour: Int
    var startMinute: Int
    var endHour: Int
    var endMinute: Int
    var weekType: WeekType
    var startWeek: Int
    var endWeek: Int

    init(
        id: UUID = UUID(),
        weekday: Int,
        startHour: Int,
        startMinute: Int,
        endHour: Int,
        endMinute: Int,
        weekType: WeekType,
        startWeek: Int,
        endWeek: Int
    ) {
        self.id = id
        self.weekday = weekday
        self.startHour = startHour
        self.startMinute = startMinute
        self.endHour = endHour
        self.endMinute = endMinute
        self.weekType = weekType
        self.startWeek = startWeek
        self.endWeek = endWeek
    }

    func toScheduleItem() -> ScheduleItem {
        ScheduleItem(
            weekday: weekday,
            startHour: startHour,
            startMinute: startMinute,
            endHour: endHour,
            endMinute: endMinute,
            weekType: weekType,
            startWeek: startWeek,
            endWeek: endWeek
        )
    }
}
