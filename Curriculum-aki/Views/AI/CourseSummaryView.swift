import SwiftUI
import SwiftData

/// View for generating AI-powered course summaries and exam review suggestions.
@MainActor
struct CourseSummaryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Course.name) private var courses: [Course]
    @State private var viewModel: CourseSummaryViewModel
    @State private var selectedCourse: Course?
    @State private var summaryMode: SummaryMode = .summary

    init(keychain: KeychainService) {
        _viewModel = State(wrappedValue: CourseSummaryViewModel(keychain: keychain))
    }

    var body: some View {
        VStack(spacing: 0) {
            coursePicker
            modeSelector
            generateButton
            summaryContent
        }
        .errorBanner($viewModel.errorMessage)
    }

    // MARK: - Course Picker

    private var coursePicker: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
            Text("选择课程")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
                .padding(.horizontal, AppTheme.Spacing.lg)

            Menu {
                ForEach(courses) { course in
                    Button {
                        selectedCourse = course
                        viewModel.resetState()
                    } label: {
                        Text(course.name)
                    }
                }
            } label: {
                HStack {
                    Text(selectedCourse?.name ?? "请选择一门课程")
                        .font(AppTheme.Typography.body())
                        .foregroundStyle(
                            selectedCourse == nil
                                ? AppTheme.Colors.textSecondary
                                : AppTheme.Colors.textPrimary
                        )
                        .dynamicTypeScaling()

                    Spacer()

                    Image(systemName: "chevron.down")
                        .font(AppTheme.Typography.caption())
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                }
                .padding(.horizontal, AppTheme.Spacing.md)
                .padding(.vertical, AppTheme.Spacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: AppTheme.CornerRadius.standard)
                        .fill(AppTheme.Colors.elevated)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.CornerRadius.standard)
                        .stroke(AppTheme.Colors.separator, lineWidth: 1)
                )
                .padding(.horizontal, AppTheme.Spacing.lg)
            }
            .accessibilityLabel("选择课程")
            .accessibilityHint("选择一门课程来生成摘要或考试复习建议")
            .accessibilityValue(selectedCourse?.name ?? "未选择")
        }
        .padding(.vertical, AppTheme.Spacing.md)
    }

    // MARK: - Mode Selector

    private var modeSelector: some View {
        HStack(spacing: 0) {
            modeButton(mode: .summary, icon: "doc.text", label: "学习摘要")
            modeButton(mode: .examReview, icon: "checkmark.circle", label: "考试复习")
        }
        .background(
            RoundedRectangle(cornerRadius: AppTheme.CornerRadius.standard)
                .fill(AppTheme.Colors.elevated)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.CornerRadius.standard)
                .stroke(AppTheme.Colors.separator, lineWidth: 1)
        )
        .padding(.horizontal, AppTheme.Spacing.lg)
    }

    @ViewBuilder
    private func modeButton(mode: SummaryMode, icon: String, label: String) -> some View {
        Button {
            summaryMode = mode
            viewModel.resetState()
        } label: {
            HStack(spacing: AppTheme.Spacing.xs) {
                Image(systemName: icon)
                    .font(AppTheme.Typography.caption())
                Text(label)
                    .font(AppTheme.Typography.caption())
            }
            .foregroundStyle(
                summaryMode == mode
                    ? AppTheme.Colors.background
                    : AppTheme.Colors.textSecondary
            )
            .padding(.horizontal, AppTheme.Spacing.md)
            .padding(.vertical, AppTheme.Spacing.sm)
            .background {
                if summaryMode == mode {
                    AppTheme.Gradients.amberAccent
                } else {
                    Color.clear
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sharp))
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Generate Button

    private var generateButton: some View {
        HStack(spacing: AppTheme.Spacing.md) {
            Button {
                guard let course = selectedCourse else { return }
                viewModel.configure(modelContext: modelContext)
                Task {
                    switch summaryMode {
                    case .summary:
                        await viewModel.generateSummary(for: course)
                    case .examReview:
                        await viewModel.generateExamReview(for: course)
                    }
                }
            } label: {
                HStack {
                    if viewModel.isStreaming {
                        ProgressView()
                            .tint(AppTheme.Colors.background)
                    }
                    Image(systemName: "sparkles")
                    Text(viewModel.isStreaming ? "生成中..." : "开始生成")
                }
                .font(AppTheme.Typography.cardTitle())
                .foregroundStyle(AppTheme.Colors.background)
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.hsrPrimary)
            .disabled(selectedCourse == nil || viewModel.isStreaming)
            .accessibilityLabel(viewModel.isStreaming ? "正在生成" : "开始生成")
            .accessibilityHint("生成\(summaryMode == .summary ? "学习摘要" : "考试复习建议")")

            if viewModel.isStreaming {
                Button {
                    viewModel.stopStreaming()
                } label: {
                    Image(systemName: "stop.circle")
                        .font(.system(size: 28))
                        .foregroundStyle(AppTheme.Colors.error)
                }
                .accessibilityLabel("停止生成")
                .accessibilityHint("停止 AI 的流式生成")
            }
        }
        .padding(.horizontal, AppTheme.Spacing.lg)
        .padding(.vertical, AppTheme.Spacing.md)
    }

    // MARK: - Summary Content

    @ViewBuilder
    private var summaryContent: some View {
        if !viewModel.responseText.isEmpty || viewModel.isStreaming {
            ScrollView {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.md) {
                    StreamingTextView(
                        text: viewModel.responseText,
                        isStreaming: viewModel.isStreaming
                    )

                    if !viewModel.isStreaming, !viewModel.responseText.isEmpty {
                        saveConversationButton
                    }
                }
                .padding(AppTheme.Spacing.md)
                .hsrGlowCard(.violet)
                .padding(AppTheme.Spacing.lg)
            }
        } else if courses.isEmpty {
            emptyCoursesState
        } else {
            noSummaryState
        }
    }

    private var saveConversationButton: some View {
        Button {
            if let course = selectedCourse {
                viewModel.configure(modelContext: modelContext)
                viewModel.saveConversation(courseName: course.name)
                viewModel.errorMessage = nil
            }
        } label: {
            HStack(spacing: AppTheme.Spacing.xs) {
                Image(systemName: "square.and.arrow.down")
                Text("保存对话记录")
            }
            .font(AppTheme.Typography.caption())
            .foregroundStyle(AppTheme.Colors.secondary)
            .padding(.horizontal, AppTheme.Spacing.md)
            .padding(.vertical, AppTheme.Spacing.xs)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sharp)
                    .fill(AppTheme.Colors.secondary.opacity(0.15))
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sharp)
                    .stroke(AppTheme.Colors.secondary.opacity(0.4), lineWidth: 1)
            )
        }
        .accessibilityLabel("保存对话记录")
        .accessibilityHint("保存当前 AI 对话记录到历史")
    }

    private var emptyCoursesState: some View {
        VStack(spacing: AppTheme.Spacing.lg) {
            Spacer()
            EmptyStateView(
                config: .noCourses,
                action: {},
                actionTitle: "去添加课程"
            )
            Spacer()
        }
    }

    private var noSummaryState: some View {
        VStack(spacing: AppTheme.Spacing.lg) {
            Spacer()

            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 48))
                .foregroundStyle(AppTheme.Colors.secondary)
                .modifier(AppTheme.Shadows.violetGlow())

            VStack(spacing: AppTheme.Spacing.sm) {
                Text("选择课程后生成摘要")
                    .font(AppTheme.Typography.sectionTitle())
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                Text("AI 将为你的课程生成学习笔记或考试复习建议")
                    .font(AppTheme.Typography.body())
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }

            Spacer()
        }
        .padding(.horizontal, AppTheme.Spacing.xl)
    }
}

// MARK: - Summary Mode

enum SummaryMode: String, CaseIterable, Sendable {
    case summary
    case examReview
}

// MARK: - Preview

#Preview {
    NavigationStack {
        CourseSummaryView(keychain: KeychainService())
            .background(AppTheme.Colors.background)
    }
    .modelContainer(PreviewData.container)
}
