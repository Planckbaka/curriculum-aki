import Foundation
import OSLog

// MARK: - AI Config ViewModel

/// Manages AI service configuration state: API key, base URL, and model selection.
@MainActor
@Observable
final class AIConfigViewModel {

    // MARK: - State

    var baseURL = "https://open.bigmodel.cn/api/paas/v4"
    var apiKey = ""
    var selectedModel = AIModel.defaultModel
    var isTestingConnection = false
    var testResult: TestResult?

    var errorMessage: String?

    // MARK: - Dependencies

    private let keychain: KeychainService

    // MARK: - Init

    init(keychain: KeychainService) {
        self.keychain = keychain
    }

    // MARK: - Load Configuration

    /// Load saved configuration from Keychain.
    func loadConfiguration() async {
        let savedBaseURL = await keychain.string(for: .baseURL)
        let savedAPIKey = await keychain.string(for: .apiKey)
        let savedModel = await keychain.string(for: .selectedModel)

        if let savedBaseURL, !savedBaseURL.isEmpty {
            baseURL = savedBaseURL
        }
        if let savedAPIKey {
            apiKey = savedAPIKey
        }
        if let savedModel, let model = AIModel(rawValue: savedModel) {
            selectedModel = model
        }
    }

    // MARK: - Save Configuration

    /// Save current configuration to Keychain.
    func saveConfiguration() async {
        guard !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "API Key 不能为空"
            return
        }

        guard let _ = URL(string: "\(baseURL)/chat/completions") else {
            errorMessage = "Base URL 格式无效"
            return
        }

        await keychain.set(apiKey, for: .apiKey)
        await keychain.set(baseURL, for: .baseURL)
        await keychain.set(selectedModel.rawValue, for: .selectedModel)

        errorMessage = nil
        let model = selectedModel.rawValue
        Logger.ai.info("AI configuration saved: model=\(model)")
    }

    // MARK: - Test Connection

    /// Test the current configuration by sending a simple request.
    func testConnection() async {
        isTestingConnection = true
        testResult = nil

        let service = ZhipuAIService(baseURL: baseURL, apiKey: apiKey)
        let messages = [ChatMessage(role: .user, content: "Hi")]

        do {
            let response = try await service.sendChat(messages: messages, model: selectedModel.rawValue)
            testResult = .success(response)
            let model = selectedModel.rawValue
            Logger.ai.info("Connection test succeeded: model=\(model)")
        } catch {
            testResult = .failure(error.localizedDescription)
            Logger.ai.error("Connection test failed: \(error.localizedDescription)")
        }

        isTestingConnection = false
    }

    // MARK: - Has Configuration

    /// Whether a valid API key is configured.
    var hasAPIKey: Bool {
        !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

// MARK: - Test Result

enum TestResult: Sendable {
    case success(String)
    case failure(String)
}

// MARK: - AI Model

/// Available Zhipu AI models.
enum AIModel: String, Sendable, Codable, CaseIterable {
    case glm4 = "glm-4"
    case glm4Flash = "glm-4-flash"
    case glm4Plus = "glm-4-plus"
    case glm5 = "glm-5"
    case glm51 = "glm-5.1"

    static let defaultModel: AIModel = .glm4Flash

    var displayName: String {
        switch self {
        case .glm4: "GLM-4"
        case .glm4Flash: "GLM-4 Flash"
        case .glm4Plus: "GLM-4 Plus"
        case .glm5: "GLM-5"
        case .glm51: "GLM-5.1"
        }
    }

    var description: String {
        switch self {
        case .glm4: "Flagship model, balanced performance"
        case .glm4Flash: "Fast response, cost-effective"
        case .glm4Plus: "Enhanced reasoning, complex tasks"
        case .glm5: "Next-gen, advanced capabilities"
        case .glm51: "Latest model, best performance"
        }
    }
}
