import SwiftUI
import SwiftData

/// View for the AI course generator feature.
/// Allows users to input natural language course descriptions
/// and confirm AI-parsed results before saving.
@MainActor
struct CourseGeneratorView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: CourseGeneratorViewModel

    init(keychain: KeychainService) {
        _viewModel = State(wrappedValue: CourseGeneratorViewModel(keychain: keychain))
    }

    var body: some View {
        VStack(spacing: 0) {
            inputSection
            responseSection
        }
        .errorBanner($viewModel.errorMessage)
    }

    // MARK: - Input Section

    private var inputSection: some View {
        VStack(spacing: AppTheme.Spacing.md) {
            HStack(alignment: .bottom, spacing: AppTheme.Spacing.sm) {
                TextField("输入课程信息，如：周二下午3点有高数，在教一301，王老师", text: $viewModel.inputText)
                    .hsrTextField()
                    .onSubmit {
                        Task { await viewModel.sendMessage() }
                    }
                    .accessibilityLabel("课程信息输入")
                    .accessibilityHint("输入自然语言描述的课程信息，AI 将自动解析并排课")

                actionButton
            }

            if viewModel.isStreaming {
                stopButton
            }
        }
        .padding(.horizontal, AppTheme.Spacing.lg)
        .padding(.vertical, AppTheme.Spacing.md)
    }

    private var actionButton: some View {
        Button {
            HapticManager.shared.buttonTap()
            Task { await viewModel.sendMessage() }
        } label: {
            Image(systemName: "arrow.up.circle.fill")
                .font(.system(size: 32))
                .foregroundStyle(
                    viewModel.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? AppTheme.Colors.textSecondary
                        : AppTheme.Colors.secondary
                )
        }
        .disabled(
            viewModel.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                || viewModel.isStreaming
        )
        .accessibilityLabel("发送")
        .accessibilityHint("发送课程信息给 AI 解析")
    }

    private var stopButton: some View {
        Button {
            HapticManager.shared.buttonTap()
            viewModel.stopStreaming()
        } label: {
            HStack(spacing: AppTheme.Spacing.xs) {
                Image(systemName: "stop.circle")
                Text("停止生成")
            }
            .font(AppTheme.Typography.caption())
            .foregroundStyle(AppTheme.Colors.error)
            .padding(.horizontal, AppTheme.Spacing.md)
            .padding(.vertical, AppTheme.Spacing.xs)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sharp)
                    .fill(AppTheme.Colors.error.opacity(0.15))
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sharp)
                    .stroke(AppTheme.Colors.error.opacity(0.4), lineWidth: 1)
            )
        }
        .accessibilityLabel("停止生成")
        .accessibilityHint("停止 AI 的流式生成")
    }

    // MARK: - Response Section

    @ViewBuilder
    private var responseSection: some View {
        if !viewModel.responseText.isEmpty || viewModel.isStreaming {
            ScrollView {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.lg) {
                    streamingResponse
                    parsedResultCard
                }
                .padding(AppTheme.Spacing.lg)
            }
        } else {
            emptyState
        }
    }

    private var streamingResponse: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            HStack(spacing: AppTheme.Spacing.xs) {
                Image(systemName: "sparkles")
                    .foregroundStyle(AppTheme.Colors.secondary)
                Text("AI 解析结果")
                    .font(AppTheme.Typography.caption())
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            }

            StreamingTextView(
                text: viewModel.responseText,
                isStreaming: viewModel.isStreaming
            )
        }
        .padding(AppTheme.Spacing.md)
        .hsrGlowCard(.violet)
    }

    @ViewBuilder
    private var parsedResultCard: some View {
        if let parsed = viewModel.parsedCourse, !viewModel.isStreaming {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.md) {
                parsedResultHeader
                parsedResultDetails(parsed: parsed)
                saveButton
            }
            .padding(AppTheme.Spacing.md)
            .hsrCard()
            .accessibilityElement(children: .combine)
            .accessibilityLabel("已解析的课程信息: \(parsed.name), \(parsed.weekdayName) \(parsed.timeRange)")
        }
    }

    private var parsedResultHeader: some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(AppTheme.Colors.success)
            Text("已解析为课程信息")
                .font(AppTheme.Typography.cardTitle())
                .foregroundStyle(AppTheme.Colors.textPrimary)
        }
    }

    private func parsedResultDetails(parsed: ParsedCourseData) -> some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            detailRow(icon: "book", label: "课程", value: parsed.name)
            if !parsed.instructor.isEmpty {
                detailRow(icon: "person", label: "教师", value: parsed.instructor)
            }
            if !parsed.location.isEmpty {
                detailRow(icon: "location", label: "地点", value: parsed.location)
            }
            detailRow(icon: "calendar", label: "时间", value: "\(parsed.weekdayName) \(parsed.timeRange)")
            detailRow(icon: "repeat", label: "周次", value: parsed.weekRange)
        }
    }

    private func detailRow(icon: String, label: String, value: String) -> some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            Image(systemName: icon)
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.accent)
                .frame(width: 20)

            Text(label)
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
                .frame(width: 40, alignment: .leading)

            Text(value)
                .font(AppTheme.Typography.body())
                .foregroundStyle(AppTheme.Colors.textPrimary)
                .dynamicTypeScaling()
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value)")
    }

    private var saveButton: some View {
        Button {
            saveCourseToCurrentSemester()
        } label: {
            HStack {
                Image(systemName: "checkmark")
                Text("确认并保存课程")
            }
            .font(AppTheme.Typography.cardTitle())
            .foregroundStyle(AppTheme.Colors.background)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.hsrPrimary)
        .accessibilityLabel("确认并保存课程")
        .accessibilityHint("将 AI 解析的课程信息保存到当前学期")
    }

    private var emptyState: some View {
        VStack(spacing: AppTheme.Spacing.lg) {
            Spacer()

            HexagonShape()
                .fill(AppTheme.Colors.secondary.opacity(0.1))
                .overlay(
                    HexagonShape()
                        .stroke(AppTheme.Colors.secondary.opacity(0.3), lineWidth: 1)
                )
                .overlay(
                    Image(systemName: "text.bubble")
                        .font(.system(size: 28))
                        .foregroundStyle(AppTheme.Colors.secondary)
                )
                .frame(width: 80, height: 80)
                .modifier(AppTheme.Shadows.violetGlow())

            VStack(spacing: AppTheme.Spacing.sm) {
                Text("AI 排课助手")
                    .font(AppTheme.Typography.sectionTitle())
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                Text("用自然语言描述课程信息，AI 帮你自动排课")
                    .font(AppTheme.Typography.body())
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }

            exampleCard

            Spacer()
        }
        .padding(.horizontal, AppTheme.Spacing.xl)
    }

    private var exampleCard: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
            Text("示例输入")
                .font(AppTheme.Typography.badge())
                .foregroundStyle(AppTheme.Colors.accent)

            Text("周二下午3点有高数，在教一301，王老师")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)

            Text("周一第1-2节 英语听力 外语楼205 李老师 单周")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
        .padding(AppTheme.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.CornerRadius.standard)
                .fill(AppTheme.Colors.elevated)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.CornerRadius.standard)
                .stroke(AppTheme.Colors.separator, lineWidth: 1)
        )
    }

    // MARK: - Actions

    private func saveCourseToCurrentSemester() {
        viewModel.configure(modelContext: modelContext)

        // Find current semester
        let descriptor = FetchDescriptor<Semester>(
            predicate: #Predicate { $0.isCurrent == true }
        )
        let currentSemester = try? modelContext.fetch(descriptor).first

        do {
            try viewModel.saveParsedCourse(semester: currentSemester)
            viewModel.saveConversation()

            // Show success and reset
            viewModel.errorMessage = nil
            viewModel.resetConversation()
        } catch {
            viewModel.errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        CourseGeneratorView(keychain: KeychainService())
            .background(AppTheme.Colors.background)
    }
    .modelContainer(PreviewData.container)
}
