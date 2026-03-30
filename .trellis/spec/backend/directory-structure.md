# Directory Structure (Services & Data)

> How services, models, and networking code are organized.

---

## Directory Layout

```
Curriculum-aki/Curriculum-aki/
├── Curriculum_akiApp.swift         # App entry, ModelContainer, service injection
├── Models/                         # SwiftData @Model classes
│   ├── Course.swift                # Course entity + extensions
│   ├── ScheduleItem.swift          # Time slot (weekday, start, end, weekType)
│   ├── Semester.swift              # Semester entity
│   └── AIConversation.swift        # AI chat history
├── Services/                       # External communication layer
│   ├── AIService.swift             # Zhipu AI HTTP client (OpenAI compat)
│   ├── SSEParser.swift             # Server-Sent Events line parser
│   ├── NotificationService.swift   # UNUserNotificationCenter wrapper
│   └── KeychainService.swift       # Secure key-value storage
├── Protocols/                      # Service protocol definitions (for DI/testing)
│   ├── AIServiceProtocol.swift
│   ├── NotificationServiceProtocol.swift
│   └── KeychainServiceProtocol.swift
├── ViewModels/                     # @Observable classes bridging Services <-> Views
│   ├── CourseGeneratorViewModel.swift
│   └── ScheduleViewModel.swift
├── Utilities/                      # Pure helpers, no side effects
│   ├── Extensions/
│   │   ├── Date+Extensions.swift
│   │   └── Color+Extensions.swift
│   ├── Constants.swift             # App-wide constants
│   └── ConflictDetector.swift      # Course conflict detection logic
├── Views/                          # SwiftUI views (see frontend spec)
└── Resources/                      # Assets, localized strings
```

---

## Service Pattern

Every service follows this pattern:

```swift
// 1. Define protocol in Protocols/ (for testability and DI)
protocol AIServiceProtocol: Sendable {
    func sendChat(_ messages: [ChatMessage]) async throws -> String
    func streamChat(_ messages: [ChatMessage]) -> AsyncThrowingStream<String, Error>
}

// 2. Implement with URLSession in Services/
struct AIService: AIServiceProtocol {
    private let baseURL: String
    private let apiKey: String

    init(baseURL: String, apiKey: String) {
        self.baseURL = baseURL
        self.apiKey = apiKey
    }
}
```

---

## Dependency Injection via @Environment

Services are created in the app entry point and injected into the view hierarchy:

```swift
// Curriculum_akiApp.swift
@main
struct Curriculum_akiApp: App {
    private let aiService: AIServiceProtocol
    private let notificationService: NotificationServiceProtocol

    init() {
        let keychain = KeychainService()
        let apiKey = keychain.getString(for: "zhipu_api_key") ?? ""
        self.aiService = AIService(baseURL: Constants.zhipuBaseURL, apiKey: apiKey)
        self.notificationService = NotificationService()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(aiService)
                .environment(notificationService)
        }
        .modelContainer(for: [Course.self, ScheduleItem.self, Semester.self])
    }
}
```

Consuming services in views:

```swift
struct AIChatView: View {
    @Environment(AIServiceProtocol.self) private var aiService
    @State private var viewModel: CourseGeneratorViewModel

    init() {
        // ViewModel receives service via init, not @Environment
    }
}
```

---

## ViewModel Pattern

ViewModels mediate between services and views. They hold UI state and call service methods:

```swift
// ViewModels/CourseGeneratorViewModel.swift
import Observation

@Observable
@MainActor
final class CourseGeneratorViewModel {
    var generatedText: String = ""
    var isGenerating: Bool = false
    var errorMessage: String?

    private let aiService: AIServiceProtocol

    init(aiService: AIServiceProtocol) {
        self.aiService = aiService
    }

    func generateSchedule(from input: String, context: [ChatMessage]) async {
        isGenerating = true
        defer { isGenerating = false }
        do {
            let messages = context + [ChatMessage(role: "user", content: input)]
            generatedText = try await aiService.sendChat(messages)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
```

---

## Where New Code Goes

| You are adding...               | Put it in...            | Example filename            |
|---------------------------------|-------------------------|-----------------------------|
| A new SwiftData entity          | `Models/`               | `ExamSchedule.swift`        |
| A new external API integration  | `Services/`             | `WeatherService.swift`      |
| A protocol for a new service    | `Protocols/`            | `WeatherServiceProtocol`    |
| UI logic for a feature          | `ViewModels/`           | `ExamViewModel.swift`       |
| A pure helper function          | `Utilities/`            | `WeekCalculator.swift`      |
| An extension on Foundation type | `Utilities/Extensions/` | `Date+Curriculum.swift`     |
| A new SwiftUI view              | `Views/`                | `ExamScheduleView.swift`    |

---

## Naming Rules

| Type            | Convention              | Example                    |
|-----------------|-------------------------|----------------------------|
| Model files     | Match entity name       | `Course.swift`             |
| Service files   | Feature + Service       | `AIService.swift`          |
| Protocol files  | Feature + Protocol      | `AIServiceProtocol.swift`  |
| ViewModel files | Feature + ViewModel     | `ScheduleViewModel.swift`  |
| Utility files   | Feature or Type+Cap     | `ConflictDetector.swift`   |
| Extension files | Type+Capability         | `Date+Extensions.swift`    |

---

## FORBIDDEN Patterns

| Pattern                                  | Reason                                  |
|------------------------------------------|------------------------------------------|
| Singletons for services                  | Use `@Environment` injection             |
| Business logic inside `@Model` classes   | Models hold data only                    |
| Network calls directly in Views          | Route through ViewModel or service       |
| `import UIKit` in service/model files    | Use Foundation and SwiftData only        |
| Force unwraps (`!`) in service code      | Use `guard let` or `??` with defaults    |
| Creating `ModelContext` manually         | Use `@ModelContext` property wrapper     |
