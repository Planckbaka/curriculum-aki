# Database Guidelines (SwiftData)

> How data is modeled, queried, and migrated using SwiftData.

## Model Definition

Use `@Model` macro on Swift classes. Every model must be `Codable`:

```swift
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
        self.id = UUID(); self.name = name; self.instructor = instructor
        self.location = location; self.colorHex = colorHex
        self.createdAt = Date(); self.updatedAt = Date(); self.scheduleItems = []
    }
}
```

## Key Models

### ScheduleItem

```swift
@Model final class ScheduleItem {
    var id: UUID
    var weekday: Int          // 1=Mon, ..., 7=Sun
    var startHour: Int; var startMinute: Int; var endHour: Int; var endMinute: Int
    var weekType: String      // "all", "odd", "even"
    var startWeek: Int; var endWeek: Int
    var course: Course?
}
```

### Semester

```swift
@Model final class Semester {
    var id: UUID; var name: String; var startDate: Date; var endDate: Date
    var totalWeeks: Int; var isCurrent: Bool
    @Relationship(deleteRule: .cascade) var courses: [Course]
}
```

### Exam

```swift
@Model final class Exam {
    var id: UUID
    var name: String
    var examDate: Date
    var startHour: Int; var startMinute: Int
    var endHour: Int; var endMinute: Int
    var location: String; var seatNumber: String; var notes: String
    var createdAt: Date
    var course: Course?  // optional relationship
}
```

> **Note**: Exam uses separate Int fields for time (startHour/startMinute/endHour/endMinute)
> rather than DateComponents, because SwiftData does not natively persist DateComponents.
> This matches the existing ScheduleItem pattern in the codebase.

### Attendance

```swift
enum AttendanceStatus: String, Codable, CaseIterable, Sendable {
    case present, absent, late, excused
}

@Model final class Attendance {
    var id: UUID
    var date: Date
    var status: AttendanceStatus
    var createdAt: Date
    var scheduleItem: ScheduleItem?  // optional relationship
    var course: Course?              // optional relationship
}
```

> **Note**: Attendance links to both Course and optionally ScheduleItem.
> Multiple Attendance records can exist per course (one per date).
> The attendance rate counts `present` + `late` as "attended".

---

## CRUD Patterns

### Create

```swift
let course = Course(name: name, colorHex: colorHex)
guard !course.name.trimmingCharacters(in: .whitespaces).isEmpty else {
    throw CurriculumError.validation("Course name cannot be empty")
}
context.insert(course)
try context.save()
```

### Read

```swift
// Reactive in views with @Query:
@Query(filter: #Predicate<Course> { $0.semester?.isCurrent == true },
       sort: \Course.name) var currentCourses: [Course]

// Imperative in ViewModels with FetchDescriptor:
let descriptor = FetchDescriptor<Course>(predicate: #Predicate { $0.semester?.isCurrent == true })
let courses = try context.fetch(descriptor)

// Sorting: use SortDescriptor(\Course.createdAt, order: .reverse) in @Query or FetchDescriptor
```

### Update

```swift
course.name = newName
course.updatedAt = Date()  // SwiftData tracks changes automatically
```

### Delete

```swift
context.delete(course)  // cascade delete rule removes related ScheduleItems
```

---

## ModelContainer Setup

> **Pitfall**: The `.modelContainer(for:migrationPlan:)` view modifier does NOT exist.
> Create the `ModelContainer` manually in `init()` when using a migration plan.

```swift
@main
struct Curriculum_akiApp: App {
    let container: ModelContainer
    init() {
        container = try! ModelContainer(
            for: Course.self, ScheduleItem.self, Semester.self,
            AIConversation.self, AIChatMessage.self, Exam.self, Attendance.self,
            migrationPlan: CurriculumMigrationPlan.self
        )
    }
    var body: some Scene {
        WindowGroup { ContentView() }.modelContainer(container)
    }
}
```

**In-memory for previews/tests:**

```swift
let schema = Schema([Course.self, ScheduleItem.self, Semester.self, AIConversation.self, AIChatMessage.self, Exam.self, Attendance.self])
let config = ModelConfiguration(isStoredInMemoryOnly: true)
return try! ModelContainer(for: schema, configurations: [config])
```

---

## Migration

Lightweight migrations are automatic (adding/removing optional properties with defaults).
For complex changes, use `SchemaMigrationPlan`:

```swift
enum CurriculumSchemaV1: VersionedSchema {
    static var versionIdentifier = Schema.Version(1, 0, 0)
    static let models: [any PersistentModel.Type] = [Course.self, ScheduleItem.self, Semester.self]
}
enum CurriculumSchemaV2: VersionedSchema {
    static var versionIdentifier = Schema.Version(2, 0, 0)
    static let models: [any PersistentModel.Type] = [
        Course.self, ScheduleItem.self, Semester.self,
        AIConversation.self, AIChatMessage.self,
    ]
}
enum CurriculumSchemaV3: VersionedSchema {
    static var versionIdentifier = Schema.Version(3, 0, 0)
    static let models: [any PersistentModel.Type] = [
        Course.self, ScheduleItem.self, Semester.self,
        AIConversation.self, AIChatMessage.self,
        Exam.self,
    ]
}
enum CurriculumSchemaV4: VersionedSchema {
    static var versionIdentifier = Schema.Version(4, 0, 0)
    static let models: [any PersistentModel.Type] = [
        Course.self, ScheduleItem.self, Semester.self,
        AIConversation.self, AIChatMessage.self,
        Exam.self, Attendance.self,
    ]
}
enum CurriculumMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] = [
        CurriculumSchemaV1.self,
        CurriculumSchemaV2.self,
        CurriculumSchemaV3.self,
        CurriculumSchemaV4.self,
    ]
    static let stages: [MigrationStage] = []
}
```

> Adding new model types is a lightweight migration -- no manual stages needed.
> Each new schema version must list ALL models, not just the new ones.

## Data Validation

```swift
extension Course {
    var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        colorHex.hasPrefix("#") && colorHex.count == 7
    }
}
```

## Conflict Detection

```swift
struct ConflictDetector {
    static func hasConflict(_ item1: ScheduleItem, _ item2: ScheduleItem, currentWeek: Int) -> Bool {
        guard item1.weekday == item2.weekday else { return false }
        guard weeksOverlap(item1, item2, currentWeek: currentWeek) else { return false }
        return timeOverlaps(start1: timeToInt(item1.startHour, item1.startMinute),
                            end1: timeToInt(item1.endHour, item1.endMinute),
                            start2: timeToInt(item2.startHour, item2.startMinute),
                            end2: timeToInt(item2.endHour, item2.endMinute))
    }
}
```

---

See [frontend/quality-guidelines.md](../frontend/quality-guidelines.md) for complete forbidden patterns and common mistakes.
