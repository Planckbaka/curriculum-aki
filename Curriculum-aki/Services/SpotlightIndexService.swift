import CoreSpotlight
import Foundation
import SwiftData

// MARK: - Spotlight Index Service

/// Indexes Course records into CoreSpotlight for Spotlight search integration.
///
/// Call `indexAllCourses()` when courses are created, updated, or deleted
/// to keep Spotlight results in sync with the SwiftData store.
struct SpotlightIndexService {
    private static let logger = Logger.spotlight

    /// Re-indexes all courses into Spotlight.
    /// Should be called on app launch and whenever courses change.
    @MainActor
    static func indexAllCourses(context: ModelContext) {
        let descriptor = FetchDescriptor<Course>(
            sortBy: [SortDescriptor(\.name)]
        )

        guard let courses = try? context.fetch(descriptor) else {
            Self.logger.error("Failed to fetch courses for Spotlight indexing")
            return
        }

        let items = courses.map { course in
            createSearchableItem(from: course)
        }

        CSSearchableIndex.default().indexSearchableItems(items) { error in
            if let error {
                Self.logger.error("Spotlight indexing failed: \(error.localizedDescription)")
            } else {
                Self.logger.info("Indexed \(items.count) courses in Spotlight")
            }
        }
    }

    /// Indexes a single course into Spotlight.
    @MainActor
    static func indexCourse(_ course: Course) {
        let item = createSearchableItem(from: course)
        CSSearchableIndex.default().indexSearchableItems([item]) { error in
            if let error {
                Self.logger.error("Spotlight indexing failed for \(course.name): \(error.localizedDescription)")
            }
        }
    }

    /// Removes a course from the Spotlight index.
    static func deindexCourse(id: UUID) {
        let identifier = "linmeiq.Curriculum-aki.course.\(id.uuidString)"
        CSSearchableIndex.default().deleteSearchableItems(
            withIdentifiers: [identifier]
        ) { error in
            if let error {
                Self.logger.error("Spotlight de-indexing failed: \(error.localizedDescription)")
            }
        }
    }

    /// Removes all course items from the Spotlight index.
    static func deindexAll() {
        CSSearchableIndex.default().deleteAllSearchableItems { error in
            if let error {
                Self.logger.error("Spotlight clear failed: \(error.localizedDescription)")
            } else {
                Self.logger.info("Cleared all Spotlight index entries")
            }
        }
    }

    // MARK: - Private

    private static func createSearchableItem(from course: Course) -> CSSearchableItem {
        let identifier = "linmeiq.Curriculum-aki.course.\(course.id.uuidString)"

        let attributeSet = CSSearchableItemAttributeSet(contentType: .text)
        attributeSet.title = course.name
        attributeSet.contentDescription = buildDescription(
            instructor: course.instructor,
            location: course.location
        )
        attributeSet.keywords = buildKeywords(course: course)

        // Deep link to open the app when tapping the Spotlight result
        attributeSet.relatedUniqueIdentifier = identifier

        let item = CSSearchableItem(
            uniqueIdentifier: identifier,
            domainIdentifier: "linmeiq.Curriculum-aki.courses",
            attributeSet: attributeSet
        )

        item.expirationDate = nil

        return item
    }

    private static func buildDescription(instructor: String, location: String) -> String {
        var parts: [String] = []
        if !instructor.isEmpty {
            parts.append("教师: \(instructor)")
        }
        if !location.isEmpty {
            parts.append("教室: \(location)")
        }
        return parts.joined(separator: " | ")
    }

    private static func buildKeywords(course: Course) -> [String] {
        var keywords: [String] = []
        keywords.append(course.name)
        if !course.instructor.isEmpty {
            keywords.append(course.instructor)
        }
        if !course.location.isEmpty {
            keywords.append(course.location)
        }
        return keywords
    }
}
