# Directory Structure (Services & Data)

> How services, models, and networking code are organized.

---

## Directory Layout

```text
Curriculum-aki/Curriculum-aki/
├── App/
│   └── Curriculum_akiApp.swift         # App entry, ModelContainer, service injection
├── Models/                             # SwiftData @Model classes
│   ├── Course.swift, ScheduleItem.swift, Semester.swift, Exam.swift
│   ├── Shared/                         # Codable types shared with widget extension
│   └── MigrationPlan.swift             # Schema versioning and migration stages
├── Services/                           # External communication layer (AI, SSE, notifications, keychain)
│   ├── NotificationService.swift       # Local notification scheduling (actor-based)
│   ├── ScheduleDataService.swift       # Schedule data queries and shared data refresh
│   └── SpotlightIndexService.swift     # CoreSpotlight course indexing
├── Intents/                            # App Intents (Siri, Shortcuts, Spotlight, Control Center)
│   ├── CourseEntity.swift              # AppEntity + EntityQuery + ModelContextProvider
│   ├── CurriculumShortcuts.swift       # AppShortcutsProvider (voice phrases)
│   ├── GetTodaySchedule.swift          # Intent + ScheduleItemEntity
│   ├── GetNextClass.swift              # Intent for next class
│   ├── GetWeekSchedule.swift           # Intent for week schedule
│   ├── NextClassControl.swift          # ControlWidget for Control Center (iOS 18+)
│   └── ScheduleQueryHelper.swift       # Shared query logic for Intents
├── ViewModels/                         # @Observable classes bridging Services <-> Views
│   └── CourseViewModel, ScheduleViewModel, SemesterViewModel, ExamViewModel, StatisticsViewModel
├── Utilities/                          # Pure helpers, no side effects
│   ├── AppError.swift, AppTheme.swift, ConflictDetector.swift, Constants.swift
│   ├── Logger+Categories.swift, PreviewData.swift
│   ├── Extensions/                     # Color+, Date+, View+
│   └── Shapes/                         # ChamferedCorner, Diamond, Hexagon
├── Views/                              # SwiftUI views (see frontend spec)
│   ├── AI/, Course/, Exam/, Schedule/, Semester/, Settings/, Shared/
└── Assets.xcassets/
```

---

## Service Pattern

1. **Define protocol** in `Services/` (for testability and DI)
2. **Implement** with URLSession in `Services/`
3. **Inject** via `.environment()` in app entry point (see [frontend/state-management.md](../frontend/state-management.md))
4. **Consume** via `@Environment(ServiceProtocol.self)` or via init in ViewModels

---

## Where New Code Goes

| Adding...                         | Directory              | Example                   |
|-----------------------------------|------------------------|---------------------------|
| SwiftData entity                  | `Models/`              | `ExamSchedule.swift`      |
| External API integration          | `Services/`            | `WeatherService.swift`    |
| Service protocol                  | `Services/`            | `WeatherServiceProtocol`  |
| App Intent action                 | `Intents/`             | `GetNextClass.swift`      |
| AppEntity or EntityQuery          | `Intents/`             | `CourseEntity.swift`      |
| Spotlight indexing logic          | `Services/`            | `SpotlightIndexService.swift` |
| UI logic for a feature            | `ViewModels/`          | `ExamViewModel.swift`     |
| Pure helper function              | `Utilities/`           | `WeekCalculator.swift`    |
| Extension on Foundation type      | `Utilities/Extensions/`| `Date+Curriculum.swift`   |
| SwiftUI view                      | `Views/`               | `ExamScheduleView.swift`  |

---

## Naming Rules

| Type      | Convention          | Example                   |
|-----------|----------------------|---------------------------|
| Model     | Match entity name    | `Course.swift`            |
| Service   | Feature + Service    | `AIService.swift`         |
| Protocol  | Feature + Protocol   | `AIServiceProtocol.swift` |
| Intent    | Verb + Noun          | `GetNextClass.swift`      |
| AppEntity | Noun + Entity        | `CourseEntity.swift`      |
| ViewModel | Feature + ViewModel  | `ScheduleViewModel.swift` |
| Utility   | Feature or Type+Cap  | `ConflictDetector.swift`  |
| Extension | Type+Capability      | `Date+Extensions.swift`   |

---

## FORBIDDEN Patterns

- **Singletons for services** -- Use `@Environment` injection
  - Exception: `ModelContextProvider` in `Intents/CourseEntity.swift` is a necessary singleton because App Intents are initialized by the system and cannot receive injected dependencies.
- **Business logic inside `@Model`** -- Models hold data only
- **Network calls in Views** -- Route through ViewModel or service
- **`import UIKit` in service/model files** -- Use Foundation and SwiftData only
- **Force unwraps (`!`) in service code** -- Use `guard let` or `??`
- **Creating `ModelContext` manually** -- Use `@ModelContext` property wrapper

## App Intents Architecture

### Why Intents/ is separate from Services/

App Intents (Siri, Shortcuts, Spotlight, Control Center) require conforming to system protocols (`AppIntent`, `AppEntity`, `ControlWidget`) that the OS instantiates directly. They cannot receive SwiftUI `@Environment` dependencies, so they access SwiftData through `ModelContextProvider.shared`.

### ModelContextProvider pattern

```swift
// Registered once at app launch in Curriculum_akiApp.init()
ModelContextProvider.configure(container: container)

// Accessed in App Intents
let context = ModelContextProvider.shared.context
```

The `enum` case with `static let shared` is the minimal viable pattern for App Intents DI. Do NOT replicate this pattern in other layers -- use `@Environment` injection instead.

### ScheduleQueryHelper

`Intents/ScheduleQueryHelper.swift` encapsulates the same week-type filtering and time logic as `ScheduleDataService` but returns lightweight `IntentScheduleItem` structs. This avoids importing the full shared data model into the Intents layer.
