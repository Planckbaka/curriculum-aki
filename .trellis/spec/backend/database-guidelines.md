# Database Guidelines (SwiftData)

> How data is modeled, queried, and migrated using SwiftData.

---

## Model Definition

Use `@Model` macro on Swift classes. Every model must be `Codable`:

```swift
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

    init(name: String, instructor: String = "", location: String = "", colorHex: String = "#4A90D9") {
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
```

---

## Key Models

### ScheduleItem

```swift
@Model
final class ScheduleItem {
    var id: UUID
    var weekday: Int          // 1=Mon, 2=Tue, ..., 7=Sun
    var startHour: Int        // 8, 9, 10, ... (period 1=8, period 2=9, etc.)
    var startMinute: Int
    var endHour: Int
    var endMinute: Int
    var weekType: String      // "all", "odd", "even" — stored as String for SwiftData
    // Use WeekType enum in business logic (see type-safety.md):
    //   var weekTypeEnum: WeekType { WeekType(rawValue: weekType) ?? .all }
    var startWeek: Int        // starting week number
    var endWeek: Int          // ending week number

    var course: Course?
}
```

### Semester

```swift
@Model
final class Semester {
    var id: UUID
    var name: String          // "2025-2026 Fall Semester"
    var startDate: Date
    var endDate: Date
    var totalWeeks: Int
    var isCurrent: Bool

    @Relationship(deleteRule: .cascade)
    var courses: [Course]
}
```

### AIConversation

```swift
@Model
final class AIConversation {
    var id: UUID
    var messages: [ChatMessage]  // Stored as Codable JSON
    var createdAt: Date
    var title: String
}
```

---

## CRUD Patterns

### Create

```swift
@ModelContext var context

func addCourse(name: String, colorHex: String) throws {
    let course = Course(name: name, colorHex: colorHex)
    guard !course.name.trimmingCharacters(in: .whitespaces).isEmpty else {
        throw CurriculumError.validation("Course name cannot be empty")
    }
    context.insert(course)
    try context.save()
}
```

### Read with @Query (reactive in views)

```swift
struct CourseListView: View {
    @Query(
        filter: #Predicate<Course> { $0.semester?.isCurrent == true },
        sort: \Course.name
    ) var currentCourses: [Course]

    var body: some View {
        List(currentCourses) { course in
            Text(course.name)
        }
    }
}
```

### Read with FetchDescriptor (imperative in ViewModels)

```swift
func coursesFor(weekday: Int, week: Int, context: ModelContext) throws -> [Course] {
    let descriptor = FetchDescriptor<Course>(
        predicate: #Predicate { $0.semester?.isCurrent == true }
    )
    let allCourses = try context.fetch(descriptor)
    return allCourses.filter { course in
        course.scheduleItems.contains { item in
            item.weekday == weekday &&
            (item.weekType == "all" ||
             (item.weekType == "odd" && week % 2 == 1) ||
             (item.weekType == "even" && week % 2 == 0)) &&
            week >= item.startWeek && week <= item.endWeek
        }
    }
}
```

### Update

```swift
func renameCourse(_ course: Course, newName: String) {
    course.name = newName
    course.updatedAt = Date()
    // SwiftData tracks changes automatically
}
```

### Delete

```swift
func deleteCourse(_ course: Course) {
    // cascade delete rule removes related ScheduleItems automatically
    context.delete(course)
}
```

---

## Sorting

```swift
// In @Query
@Query(sort: [SortDescriptor(\Course.createdAt, order: .reverse)])
var recentCourses: [Course]

// In FetchDescriptor
let descriptor = FetchDescriptor<Course>(
    sortBy: SortDescriptor(\.name)
)
```

---

## ModelContainer Setup

> **Pitfall**: The `.modelContainer(for:migrationPlan:)` view modifier does NOT exist.
> When using a migration plan, create the `ModelContainer` manually in `init()`.

```swift
// In App entry point:
@main
struct Curriculum_akiApp: App {
    let container: ModelContainer

    init() {
        do {
            container = try ModelContainer(
                for: Course.self, ScheduleItem.self, Semester.self,
                migrationPlan: CurriculumMigrationPlan.self
            )
        } catch {
            fatalError("Could not initialize ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(container)
    }
}
```

### Without Migration Plan (simple case)

```swift
// This works when you don't need a migration plan:
.modelContainer(for: [Course.self, ScheduleItem.self, Semester.self])
```

### In-Memory Container (for previews and tests)

```swift
@MainActor
static let previewContainer: ModelContainer = {
    let schema = Schema([Course.self, ScheduleItem.self, Semester.self])
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    // swiftlint:disable:next force_try
    return try! ModelContainer(for: schema, configurations: [config])
}()
```

> **Note**: CoreData "Failed to stat path" warnings on first simulator run are normal —
> SwiftData auto-creates the Application Support directory (recovery succeeds).

---

## Migration

SwiftData handles lightweight migrations automatically (adding/removing optional properties).
For complex changes, use `SchemaMigrationPlan`:

```swift
enum CurriculumSchemaV1: VersionedSchema {
    static var versionIdentifier = Schema.Version(1, 0, 0)
    static let models: [any PersistentModel.Type] = [
        Course.self, ScheduleItem.self, Semester.self
    ]
}

enum CurriculumMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] = [CurriculumSchemaV1.self]
    static let stages: [MigrationStage] = []
}

// Apply in app init():
// container = try ModelContainer(
//     for: Course.self, ScheduleItem.self, Semester.self,
//     migrationPlan: CurriculumMigrationPlan.self
// )
```

Adding a new field with a default value triggers automatic migration:

```swift
var notes: String = ""  // New field with default -- auto-migrated
```

---

## Data Validation

Validate before inserting or saving:

```swift
extension Course {
    var isValid: Bool {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { return false }
        guard colorHex.hasPrefix("#") && colorHex.count == 7 else { return false }
        return true
    }
}
```

---

## Conflict Detection

```swift
struct ConflictDetector {
    static func hasConflict(
        _ item1: ScheduleItem,
        _ item2: ScheduleItem,
        currentWeek: Int
    ) -> Bool {
        guard item1.weekday == item2.weekday else { return false }

        let weekOverlap = weeksOverlap(item1, item2, currentWeek: currentWeek)
        guard weekOverlap else { return false }

        return timeOverlaps(
            start1: timeToInt(item1.startHour, item1.startMinute),
            end1: timeToInt(item1.endHour, item1.endMinute),
            start2: timeToInt(item2.startHour, item2.startMinute),
            end2: timeToInt(item2.endHour, item2.endMinute)
        )
    }
}
```

---

## FORBIDDEN Patterns

- **`import CoreData`** -- Use SwiftData exclusively in all new code.
- **Raw SQL strings** -- Use `#Predicate` and `FetchDescriptor`.
- **`fatalError()` in production model code** -- Handle errors gracefully with `do/catch`.
- **`try!` on model operations** -- Use `do/catch` or `try?` with logging.
- **Storing large blobs (images) in SwiftData** -- Store file paths, load from disk.
- **Bypassing `@Relationship` and managing foreign keys manually** -- Let SwiftData manage relationships.
- **Creating `ModelContext` manually in views** -- Use `@ModelContext` property wrapper.
- **Modifying `@Model` on a background thread** -- All SwiftData mutations must happen on `@MainActor`.

---

## Common Mistakes

- **Missing `@Relationship` for links** -- Define relationships with explicit delete rules.
- **Fetching all then filtering in Swift** -- Use `#Predicate` for server-side filtering when possible.
- **Forgetting `Codable` on `@Model`** -- Always add `Codable` conformance.
- **Using plain `Array` instead of `@Relationship`** -- Use `@Relationship(deleteRule:)` for model links.
- **Using `.modelContainer(for:migrationPlan:)` view modifier** -- Does not exist. Create `ModelContainer` manually in `init()` and pass to `.modelContainer(container)`.
- **Using `.modelContainer(for: MigrationPlan.self)`** -- Does not work. Pass model types to the initializer, not the plan type.
