import OSLog

extension Logger {
    /// General app lifecycle logging.
    static let app = Logger(subsystem: AppConstants.subsystem, category: "App")

    /// AI service (Zhipu AI) request/response logging.
    static let ai = Logger(subsystem: AppConstants.subsystem, category: "AIService")

    /// SwiftData and persistence layer logging.
    static let data = Logger(subsystem: AppConstants.subsystem, category: "Data")

    /// Local notification scheduling and delivery logging.
    static let notification = Logger(subsystem: AppConstants.subsystem, category: "Notification")

    /// Data export and import logging.
    static let export = Logger(subsystem: AppConstants.subsystem, category: "Export")

    /// Widget and Live Activity logging.
    static let widget = Logger(subsystem: AppConstants.subsystem, category: "Widget")

    /// App Intents, Siri, and Shortcuts logging.
    static let intents = Logger(subsystem: AppConstants.subsystem, category: "Intents")

    /// Spotlight indexing logging.
    static let spotlight = Logger(subsystem: AppConstants.subsystem, category: "Spotlight")
}
