# Directory Structure

> How the iOS Curriculum App codebase is organized.

## Directory Layout

```text
Curriculum-aki/
├── Curriculum-aki/                # Main app target
│   ├── App/
│   │   └── Curriculum_akiApp.swift    # @main entry point, TabView root, DI setup
│   ├── Models/                        # SwiftData @Model classes
│   │   ├── Course.swift               # Course entity
│   │   ├── ScheduleItem.swift         # Time slot entity (weekday, start/end, weekType)
│   │   ├── Semester.swift             # Semester entity
│   │   └── AIConversation.swift       # AI chat history entity
│   ├── ViewModels/                    # @Observable business logic
│   │   ├── ScheduleViewModel.swift
│   │   ├── CourseViewModel.swift
│   │   ├── CourseGeneratorViewModel.swift  # AI natural language → Course
│   │   ├── AISummaryViewModel.swift
│   │   └── SettingsViewModel.swift
│   ├── Views/
│   │   ├── Schedule/                  # Weekly/daily schedule views
│   │   │   ├── ScheduleView.swift     # Main weekly grid
│   │   │   ├── DayScheduleView.swift  # Single day timeline
│   │   │   ├── CourseBlockView.swift  # Individual course block
│   │   │   └── WeekSelectorView.swift # Week picker with 单/双周
│   │   ├── Course/                    # Course CRUD
│   │   │   ├── CourseListView.swift
│   │   │   ├── CourseDetailView.swift
│   │   │   └── CourseEditView.swift
│   │   ├── AI/                        # AI features
│   │   │   ├── AIScheduleAssistantView.swift
│   │   │   ├── AISummaryView.swift
│   │   │   └── StreamingTextView.swift # Typewriter effect
│   │   ├── Settings/                  # App settings
│   │   │   ├── SettingsView.swift
│   │   │   └── AIConfigView.swift     # base_url, api_key, model
│   │   └── Shared/                    # Reusable components
│   │       ├── ColorPickerView.swift
│   │       ├── TimeRangePicker.swift
│   │       └── WeekdayPicker.swift
│   ├── Services/                      # External communication
│   │   ├── AIService.swift            # 智谱 AI HTTP client (OpenAI compat)
│   │   ├── SSEParser.swift            # Server-Sent Events parser
│   │   ├── NotificationService.swift  # Local notifications
│   │   └── KeychainService.swift      # Secure key storage
│   ├── Utilities/                     # Extensions, constants
│   │   ├── Extensions/
│   │   │   ├── Date+Extensions.swift
│   │   │   ├── Color+Extensions.swift
│   │   │   └── View+Extensions.swift
│   │   ├── Shapes/
│   │   │   ├── ChamferedCornerShape.swift  # HSR signature chamfered card shape
│   │   │   ├── DiamondShape.swift          # Diamond/rhombus decorative marker
│   │   │   └── HexagonShape.swift          # Regular hexagon for badges/patterns
│   │   ├── AppTheme.swift                 # HSR design tokens (Colors/Typography/Spacing/Shadows)
│   │   ├── Constants.swift
│   │   └── ConflictDetector.swift
│   └── Resources/
│       └── Assets.xcassets
├── Curriculum-akiWidget/              # WidgetKit extension
│   ├── TodayScheduleWidget.swift
│   └── TodayScheduleProvider.swift
└── Curriculum-akiTests/               # Swift Testing tests
    ├── Models/
    ├── ViewModels/
    └── Services/
```

## Module Organization Rules

1. **One primary type per file** — `Course.swift` contains `Course` class + its extensions
2. **Feature-based grouping within Views/** — Each feature gets its own folder
3. **ViewModels mirror Views** — `ScheduleView` ↔ `ScheduleViewModel`
4. **Services are stateless** — Protocol-defined, injected via `@Environment`
5. **Utilities are pure** — No side effects, no external dependencies

## Naming Conventions

| Item | Convention | Example |
|------|-----------|---------|
| Swift files | Match primary type, PascalCase | `CourseListView.swift` |
| View folders | Feature name, PascalCase | `Schedule/`, `Course/` |
| Models | Noun, singular | `Course.swift`, `Semester.swift` |
| ViewModels | FeatureName + ViewModel | `ScheduleViewModel.swift` |
| Services | FeatureName + Service | `AIService.swift`, `NotificationService.swift` |
| Extensions | Type+Capability | `Date+Extensions.swift` |

## Xcode File System Sync Pitfalls

> **IMPORTANT**: This project uses `PBXFileSystemSynchronizedRootGroup` in Xcode.
> All files in the source directory are automatically included in the build.

### DO NOT use `.gitkeep` files

`.gitkeep` files will be copied into the app bundle by Xcode, causing build errors:

```
Multiple commands produce '.../Curriculum-aki.app/.gitkeep'
```

**Instead**: Let empty directories remain untracked by git. They will be created
when files are added in future development phases. Git tracks files, not directories.

### Other files to exclude from source directory

- `.swiftlint.yml` — belongs at project root, not in the source directory
- Any non-Swift resource files should go in `Resources/`
- Configuration files (`.json`, `.yaml`) should be at project root

## Adding a New Feature

When adding a new feature (e.g., "Assignments"):

1. Create `Models/Assignment.swift` (SwiftData @Model)
2. Create `ViewModels/AssignmentViewModel.swift` (@Observable)
3. Create `Views/Assignment/` folder with views
4. Create `Services/` if external data is needed
5. Register in `AppContainer.swift` if DI needed
6. Add tab in `Curriculum_akiApp.swift` if it's a main feature
