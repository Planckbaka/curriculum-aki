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
│   │   ├── Exam.swift                 # Exam entity (name, date, time, location, course link)
│   │   └── MigrationPlan.swift        # SwiftData schema migration plan
│   ├── ViewModels/                    # @Observable business logic
│   │   ├── CourseViewModel.swift
│   │   ├── SemesterViewModel.swift
│   │   ├── ScheduleViewModel.swift
│   │   ├── ExamViewModel.swift
│   │   └── StatisticsViewModel.swift
│   ├── Views/
│   │   ├── Schedule/                  # Weekly/daily schedule views (7 files)
│   │   │   ├── ScheduleView.swift         # Main weekly grid
│   │   │   ├── DayScheduleView.swift      # Single day timeline
│   │   │   ├── WeekScheduleGridView.swift # Weekly grid layout
│   │   │   ├── CourseBlockView.swift      # Individual course block
│   │   │   ├── WeekSelectorView.swift     # Week picker
│   │   │   ├── CurrentTimeIndicatorView.swift
│   │   │   └── SchedulePlaceholderView.swift
│   │   ├── Course/                    # Course CRUD
│   │   │   ├── CourseListView.swift
│   │   │   ├── CourseDetailView.swift
│   │   │   └── CourseEditView.swift
│   │   ├── Semester/                  # Semester management
│   │   │   ├── SemesterListView.swift
│   │   │   └── SemesterEditView.swift
│   │   ├── AI/                        # AI features
│   │   │   ├── AIChatView.swift           # Tab container for AI features
│   │   │   ├── CourseGeneratorView.swift  # AI course generation
│   │   │   ├── CourseSummaryView.swift    # AI course summary
│   │   │   ├── ScheduleAnalysisView.swift # AI schedule analysis
│   │   │   └── StreamingTextView.swift    # Streaming text display component
│   │   ├── Settings/                  # App settings (placeholder)
│   │   │   └── SettingsPlaceholderView.swift
│   │   ├── Exam/                      # Exam schedule management
│   │   │   ├── ExamListView.swift
│   │   │   └── ExamEditView.swift
│   │   └── Shared/                    # Reusable components
│   │       ├── ColorPickerView.swift
│   │       ├── TimeRangePicker.swift
│   │       ├── WeekdayPicker.swift
│   │       ├── ErrorBannerView.swift
│   │       ├── ShimmerView.swift
│   │       ├── EmptyStateView.swift
│   │       └── StatisticsCardView.swift
│   ├── Utilities/
│   │   ├── Extensions/
│   │   │   ├── Date+Extensions.swift
│   │   │   ├── Color+Extensions.swift
│   │   │   └── View+Extensions.swift
│   │   ├── Shapes/
│   │   │   ├── ChamferedCornerShape.swift  # HSR signature chamfered card shape
│   │   │   ├── DiamondShape.swift          # Diamond/rhombus decorative marker
│   │   │   └── HexagonShape.swift          # Regular hexagon for badges/patterns
│   │   ├── AppTheme.swift                 # HSR design tokens (Colors/Typography/Spacing/Shadows)
│   │   ├── AppError.swift                 # App-wide error types
│   │   ├── Constants.swift                # Shared constants
│   │   ├── ConflictDetector.swift         # Schedule conflict detection
│   │   ├── PreviewData.swift              # Preview mock data
│   │   └── Logger+Categories.swift        # Logger categories
│   └── Resources/
│       └── Assets.xcassets
├── Curriculum-akiTests/               # Unit test target (Swift Testing)
│   ├── Helpers/
│   │   ├── MockAIService.swift            # Mock AIServiceProtocol implementation
│   │   ├── MockURLProtocol.swift          # URLProtocol subclass for HTTP mocking
│   │   └── TestModelContainer.swift       # In-memory ModelContainer + test data factories
│   ├── Models/
│   │   ├── CourseTests.swift
│   │   ├── ScheduleItemTests.swift
│   │   ├── SemesterTests.swift
│   │   └── ExamTests.swift
│   ├── Services/
│   │   ├── SSEParserTests.swift
│   │   └── MockAIServiceTests.swift
│   └── Utilities/
│       ├── ConflictDetectorTests.swift
│       ├── AppErrorTests.swift
│       └── DateExtensionTests.swift
├── Curriculum-aki-Widget/             # Widget extension target
├── .swiftlint.yml                     # SwiftLint configuration
└── Curriculum-aki.xcodeproj/          # Xcode project
```

## Module Organization Rules

1. **One primary type per file** -- `Course.swift` contains `Course` class + its extensions
2. **Feature-based grouping within Views/** -- Each feature gets its own folder
3. **ViewModels mirror Views** -- `ScheduleView` <-> `ScheduleViewModel`
4. **Utilities are pure** -- No side effects, no external dependencies

## Xcode File System Sync Pitfalls

> **IMPORTANT**: This project uses `PBXFileSystemSynchronizedRootGroup` in Xcode.
> All files in the source directory are automatically included in the build.

### DO NOT use `.gitkeep` files

`.gitkeep` files will be copied into the app bundle by Xcode, causing build errors:

```text
Multiple commands produce '.../Curriculum-aki.app/.gitkeep'
```

**Instead**: Let empty directories remain untracked by git. They will be created
when files are added in future development phases.

## Adding a New Feature

1. Create `Models/YourModel.swift` (SwiftData @Model)
2. Create `ViewModels/YourViewModel.swift` (@Observable)
3. Create `Views/YourFeature/` folder with views
4. Add tab in `Curriculum_akiApp.swift` if it's a main feature
