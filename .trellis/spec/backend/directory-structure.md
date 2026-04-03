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
│   └── MigrationPlan.swift             # Schema versioning and migration stages
├── Services/                           # External communication layer (AI, SSE, notifications, keychain)
│   └── NotificationService.swift       # Local notification scheduling (actor-based)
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
| ViewModel | Feature + ViewModel  | `ScheduleViewModel.swift` |
| Utility   | Feature or Type+Cap  | `ConflictDetector.swift`  |
| Extension | Type+Capability      | `Date+Extensions.swift`   |

---

## FORBIDDEN Patterns

- **Singletons for services** -- Use `@Environment` injection
- **Business logic inside `@Model`** -- Models hold data only
- **Network calls in Views** -- Route through ViewModel or service
- **`import UIKit` in service/model files** -- Use Foundation and SwiftData only
- **Force unwraps (`!`) in service code** -- Use `guard let` or `??`
- **Creating `ModelContext` manually** -- Use `@ModelContext` property wrapper
