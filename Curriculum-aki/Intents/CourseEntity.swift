import AppIntents
import Foundation
import SwiftData

// MARK: - CourseEntity

/// Represents a Course as an AppEntity for use in Siri, Spotlight, and Shortcuts.
struct CourseEntity: AppEntity {
    static var typeDisplayRepresentation = TypeDisplayRepresentation(
        name: "课程"
    )

    static var defaultQuery = CourseEntityQuery()

    var id: UUID
    var name: String
    var instructor: String
    var location: String
    var colorHex: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(name)",
            subtitle: "\(instructor) - \(location)"
        )
    }
}

// MARK: - Entity Query

/// Queries CourseEntity instances from SwiftData for Shortcuts and Siri.
struct CourseEntityQuery: EntityQuery {
    @MainActor
    func entities(for identifiers: [UUID]) async -> [CourseEntity] {
        let context = ModelContextProvider.shared.context
        let descriptor = FetchDescriptor<Course>()
        let allCourses = (try? context.fetch(descriptor)) ?? []
        let filtered = allCourses.filter { identifiers.contains($0.id) }
        return filtered.map { $0.toEntity() }
    }

    @MainActor
    func suggestedEntities() async -> [CourseEntity] {
        let context = ModelContextProvider.shared.context
        let descriptor = FetchDescriptor<Course>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        let courses = (try? context.fetch(descriptor)) ?? []
        return courses.map { $0.toEntity() }
    }
}

// MARK: - Course to Entity Conversion

extension Course {
    func toEntity() -> CourseEntity {
        CourseEntity(
            id: id,
            name: name,
            instructor: instructor,
            location: location,
            colorHex: colorHex
        )
    }
}

// MARK: - ModelContext Provider

/// Provides a shared ModelContext for use in App Intents.
///
/// App Intents run outside the normal SwiftUI lifecycle and need
/// independent access to the SwiftData store. The app registers its
/// existing ModelContainer on launch via ``configure(container:)`` so
/// that Intents reuse the same container rather than creating a second one.
///
/// - Note: This is a necessary exception to the "no singleton" rule.
///   App Intents cannot receive injected dependencies because the system
///   initializes intent types directly.
enum ModelContextProvider {
    private static var _container: ModelContainer?

    static let shared = ModelContextProvider()

    @MainActor
    var context: ModelContext {
        guard let container = Self._container else {
            Logger.intents.error("ModelContextProvider accessed before configure(container:) was called")
            fatalError("ModelContextProvider: Container not configured. Call configure(container:) at app launch.")
        }
        return container.mainContext
    }

    /// Register the app's existing ModelContainer for use by App Intents.
    /// Must be called once during app initialization.
    static func configure(container: ModelContainer) {
        _container = container
    }
}
