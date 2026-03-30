import Foundation

/// Top-level error type for the Curriculum app.
enum AppError: Sendable, LocalizedError {
    case database(Error)
    case validation(String)

    var errorDescription: String? {
        switch self {
        case .database: "数据操作失败"
        case .validation(let message): message
        }
    }
}
