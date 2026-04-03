import SwiftUI
import SwiftData

// MARK: - Schedule Analysis View

/// View for AI-powered schedule analysis.
/// Displays schedule metrics locally and supports AI-powered analysis streaming.
@MainActor
struct ScheduleAnalysisView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Course.name) private var courses: [Course]
    @State private var viewModel: ScheduleAnalysisViewModel
    @State private var currentWeek = 1

    init(keychain: KeychainService) {
        _viewModel = State(wrappedValue: ScheduleAnalysisViewModel(keychain: keychain))
    }

    var body: some View {
        VStack(spacing: 0) {
            metricsSummary
            analysisModeSelector
            actionSection
            analysisContent
        }
        .errorBanner($viewModel.errorMessage)
        .onAppear {
            updateCurrentWeek()
        }
    }

    // MARK: - Metrics Summary
    private var metricsSummary: some View {
        let metrics = ScheduleAnalysisViewModel.calculateMetrics(
            courses: courses,
            currentWeek: currentWeek
        )
        return VStack(spacing: AppTheme.Spacing.sm) {
            HStack(spacing: AppTheme.Spacing.md) {
                metricChip(
                    icon: "book",
                    value: "\(metrics.totalCourses)",
                    label: "课程"
                )
                metricChip(
                    icon: "clock",
                    value: String(format: "%.1f", metrics.averageDailyHours),
                    label: "日均课时"
                )
                metricChip(
                    icon: "calendar",
                    value: "\(metrics.weekdaysUsed)",
                    label: "上课天数"
                )
                if metrics.conflictPairs.isEmpty {
                    metricChip(
                        icon: "checkmark.circle",
                        value: "无",
                        label: "冲突"
                    )
                } else {
                    metricChip(
                        icon: "exclamationmark.triangle",
                        value: "\(metrics.conflictPairs.count)",
                        label: "冲突",
                        highlight: true
                    )
                }
            }
        }
        .padding(.horizontal, AppTheme.Spacing.lg)
        .padding(.vertical, AppTheme.Spacing.md)
    }

    private func metricChip(icon: String, value: String, label: String, highlight: Bool = false) -> some View {
        VStack(spacing: AppTheme.Spacing.xs) {
            Image(systemName: icon)
                .font(AppTheme.Typography.caption())
                .foregroundStyle(highlight ? AppTheme.Colors.error : AppTheme.Colors.accent)
            Text(value)
                .font(AppTheme.Typography.cardTitle())
                .foregroundStyle(AppTheme.Colors.textPrimary)
            Text(label)
                .font(AppTheme.Typography.badge())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppTheme.Spacing.sm)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.CornerRadius.standard)
                .fill(AppTheme.Colors.elevated)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.CornerRadius.standard)
                .stroke(
                    highlight ? AppTheme.Colors.error.opacity(0.4) : AppTheme.Colors.separator,
                    lineWidth: 1
                )
        )
    }

    // MARK: - Analysis Mode Selector
    private var analysisModeSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: AppTheme.Spacing.sm) {
                ForEach(ScheduleAnalysisMode.allCases, id: \.self) { mode in
                    analysisModeButton(mode: mode)
                }
            }
            .padding(.horizontal, AppTheme.Spacing.lg)
        }
    }

    @ViewBuilder
    private func analysisModeButton(mode: ScheduleAnalysisMode) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                viewModel.analysisMode = mode
            }
        } label: {
            HStack(spacing: AppTheme.Spacing.xs) {
                Image(systemName: mode.icon)
                    .font(AppTheme.Typography.badge())
                Text(mode.displayName)
                    .font(AppTheme.Typography.badge())
            }
            .foregroundStyle(
                viewModel.analysisMode == mode
                    ? AppTheme.Colors.background
                    : AppTheme.Colors.textSecondary
            )
            .padding(.horizontal, AppTheme.Spacing.md)
            .padding(.vertical, AppTheme.Spacing.xs)
            .background {
                if viewModel.analysisMode == mode {
                    AppTheme.Gradients.amberAccent
                } else {
                    AppTheme.Colors.elevated
                }
            }
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .stroke(
                        viewModel.analysisMode == mode
                            ? Color.clear
                            : AppTheme.Colors.separator,
                        lineWidth: 1
                    )
            )
        }
    }

    // MARK: - Action Section
    private var actionSection: some View {
        HStack(spacing: AppTheme.Spacing.md) {
            Button {
                viewModel.configure(modelContext: modelContext)
                Task {
                    await viewModel.analyzeSchedule(courses: courses, currentWeek: currentWeek)
                }
            } label: {
                HStack {
                    if viewModel.isStreaming {
                        ProgressView()
                            .tint(AppTheme.Colors.background)
                    }
                    Image(systemName: "sparkles")
                    Text(viewModel.isStreaming ? "分析中..." : "开始分析")
                }
                .font(AppTheme.Typography.cardTitle())
                .foregroundStyle(AppTheme.Colors.background)
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.hsrPrimary)
            .disabled(courses.isEmpty || viewModel.isStreaming)
            if viewModel.isStreaming {
                Button {
                    viewModel.stopStreaming()
                } label: {
                    Image(systemName: "stop.circle")
                        .font(.system(size: 28))
                        .foregroundStyle(AppTheme.Colors.error)
                }
            }
        }
        .padding(.horizontal, AppTheme.Spacing.lg)
        .padding(.vertical, AppTheme.Spacing.sm)
    }

    // MARK: - Analysis Content
    @ViewBuilder
    private var analysisContent: some View {
        if !viewModel.responseText.isEmpty || viewModel.isStreaming {
            analysisResult
        } else if courses.isEmpty {
            emptyCoursesState
        } else {
            modeDescriptionState
        }
    }

    private var analysisResult: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.md) {
                StreamingTextView(
                    text: viewModel.responseText,
                    isStreaming: viewModel.isStreaming
                )
                if !viewModel.isStreaming, !viewModel.responseText.isEmpty {
                    resultActions
                }
            }
            .padding(AppTheme.Spacing.md)
            .hsrGlowCard(.violet)
            .padding(AppTheme.Spacing.lg)
        }
    }

    private var resultActions: some View {
        HStack(spacing: AppTheme.Spacing.md) {
            Button {
                viewModel.configure(modelContext: modelContext)
                viewModel.saveConversation()
                viewModel.errorMessage = nil
            } label: {
                HStack(spacing: AppTheme.Spacing.xs) {
                    Image(systemName: "square.and.arrow.down")
                    Text("保存记录")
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
            Button {
                viewModel.resetState()
            } label: {
                HStack(spacing: AppTheme.Spacing.xs) {
                    Image(systemName: "arrow.counterclockwise")
                    Text("重新分析")
                }
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
                .padding(.horizontal, AppTheme.Spacing.md)
                .padding(.vertical, AppTheme.Spacing.xs)
                .background(
                    RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sharp)
                        .fill(AppTheme.Colors.elevated)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sharp)
                        .stroke(AppTheme.Colors.separator, lineWidth: 1)
                )
            }
            Spacer()
        }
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

    private var modeDescriptionState: some View {
        VStack(spacing: AppTheme.Spacing.lg) {
            Spacer()
            Image(systemName: viewModel.analysisMode.icon)
                .font(.system(size: 48))
                .foregroundStyle(AppTheme.Colors.secondary)
                .modifier(AppTheme.Shadows.violetGlow())
            VStack(spacing: AppTheme.Spacing.sm) {
                Text(viewModel.analysisMode.displayName)
                    .font(AppTheme.Typography.sectionTitle())
                    .foregroundStyle(AppTheme.Colors.textPrimary)
                Text(viewModel.analysisMode.description)
                    .font(AppTheme.Typography.body())
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            localInsightsCard
            Spacer()
        }
        .padding(.horizontal, AppTheme.Spacing.xl)
    }

    private var localInsightsCard: some View {
        let metrics = ScheduleAnalysisViewModel.calculateMetrics(
            courses: courses,
            currentWeek: currentWeek
        )
        return VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            Text("快速概览")
                .font(AppTheme.Typography.badge())
                .foregroundStyle(AppTheme.Colors.accent)
            if let busiest = metrics.busiestDay {
                let dayName = Weekday(rawValue: busiest.weekday)?.displayName ?? "未知"
                insightRow(
                    icon: "flame",
                    text: "最忙：\(dayName)（\(String(format: "%.1f", busiest.hours))小时）"
                )
            }
            let totalFreeSlots = metrics.freeSlotsByDay.flatMap(\.slots).count
            insightRow(
                icon: "clock",
                text: "空闲时段：\(totalFreeSlots) 个可用时间段"
            )
            if metrics.conflictPairs.isEmpty {
                insightRow(
                    icon: "checkmark.circle",
                    text: "无时间冲突"
                )
            } else {
                insightRow(
                    icon: "exclamationmark.triangle",
                    text: "发现 \(metrics.conflictPairs.count) 处时间冲突",
                    highlight: true
                )
            }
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

    private func insightRow(icon: String, text: String, highlight: Bool = false) -> some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            Image(systemName: icon)
                .font(AppTheme.Typography.caption())
                .foregroundStyle(highlight ? AppTheme.Colors.error : AppTheme.Colors.accent)
                .frame(width: 20)
            Text(text)
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
    }

    // MARK: - Helpers
    private func updateCurrentWeek() {
        let descriptor = FetchDescriptor<Semester>(
            predicate: #Predicate { $0.isCurrent == true }
        )
        if let semester = try? modelContext.fetch(descriptor).first {
            let scheduleVM = ScheduleViewModel()
            currentWeek = scheduleVM.currentWeekNumber(from: semester.startDate)
        }
    }
}

// MARK: - Preview
#Preview {
    NavigationStack {
        ScheduleAnalysisView(keychain: KeychainService())
            .background(AppTheme.Colors.background)
    }
    .modelContainer(PreviewData.container)
}
