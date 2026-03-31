import SwiftUI

/// AI service configuration view for setting up Zhipu AI API access.
struct AIConfigView: View {
    @State private var viewModel: AIConfigViewModel

    init(keychain: KeychainService) {
        _viewModel = State(wrappedValue: AIConfigViewModel(keychain: keychain))
    }

    var body: some View {
        Form {
            apiSection
            modelSection
            testSection
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.Colors.background)
        .navigationTitle("AI 配置")
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.loadConfiguration() }
        .errorBanner($viewModel.errorMessage)
    }

    // MARK: - API Configuration

    private var apiSection: some View {
        Section {
            TextField("Base URL", text: $viewModel.baseURL)
                .hsrTextField()
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)

            SecureField("API Key", text: $viewModel.apiKey)
                .hsrTextField()
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
        } header: {
            Text("API 配置")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
    }

    // MARK: - Model Selection

    private var modelSection: some View {
        Section {
            Picker("模型", selection: $viewModel.selectedModel) {
                ForEach(AIModel.allCases, id: \.self) { model in
                    VStack(alignment: .leading) {
                        Text(model.displayName)
                        Text(model.description)
                            .font(AppTheme.Typography.caption())
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                    }
                    .tag(model)
                }
            }
            .pickerStyle(.menu)
        } header: {
            Text("模型选择")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
    }

    // MARK: - Test Connection

    private var testSection: some View {
        Section {
            testButton

            if let result = viewModel.testResult {
                testResultView(result)
            }
        } header: {
            Text("连接测试")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
    }

    private var testButton: some View {
        Button {
            Task {
                await viewModel.saveConfiguration()
                await viewModel.testConnection()
            }
        } label: {
            HStack {
                if viewModel.isTestingConnection {
                    ProgressView()
                        .tint(AppTheme.Colors.background)
                }

                Text(viewModel.isTestingConnection ? "测试中..." : "测试连接")
                    .font(AppTheme.Typography.cardTitle())
                    .foregroundStyle(AppTheme.Colors.background)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.hsrPrimary)
        .disabled(viewModel.isTestingConnection || !viewModel.hasAPIKey)
    }

    @ViewBuilder
    private func testResultView(_ result: TestResult) -> some View {
        switch result {
        case .success(let response):
            HStack(alignment: .top, spacing: AppTheme.Spacing.sm) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(AppTheme.Colors.success)
                    .font(AppTheme.Typography.cardTitle())

                VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                    Text("连接成功")
                        .font(AppTheme.Typography.cardTitle())
                        .foregroundStyle(AppTheme.Colors.textPrimary)

                    Text(response.prefix(100))
                        .font(AppTheme.Typography.caption())
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        .lineLimit(3)
                }
            }
            .padding(AppTheme.Spacing.md)
            .listRowBackground(AppTheme.Colors.surface)

        case .failure(let message):
            HStack(alignment: .top, spacing: AppTheme.Spacing.sm) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(AppTheme.Colors.error)
                    .font(AppTheme.Typography.cardTitle())

                VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                    Text("连接失败")
                        .font(AppTheme.Typography.cardTitle())
                        .foregroundStyle(AppTheme.Colors.textPrimary)

                    Text(message)
                        .font(AppTheme.Typography.caption())
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        .lineLimit(3)
                }
            }
            .padding(AppTheme.Spacing.md)
            .listRowBackground(AppTheme.Colors.surface)
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        AIConfigView(keychain: KeychainService())
            .background(AppTheme.Colors.background)
    }
}
