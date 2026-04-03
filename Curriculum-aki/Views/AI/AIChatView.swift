import SwiftUI
import SwiftData

/// Main AI features view with tab navigation between course generator, course summary, and schedule analysis.
@MainActor
struct AIChatView: View {
    @State private var selectedTab: AITab = .courseGenerator

    let keychain: KeychainService

    var body: some View {
        VStack(spacing: 0) {
            aiTabSelector
            aiTabContent
        }
        .background(AppTheme.Colors.background)
    }

    // MARK: - Tab Selector

    private var aiTabSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 0) {
                aiTabButton(
                    tab: .courseGenerator,
                    icon: "text.bubble.fill",
                    label: "AI 排课"
                )
                aiTabButton(
                    tab: .courseSummary,
                    icon: "doc.text.fill",
                    label: "课程摘要"
                )
                aiTabButton(
                    tab: .scheduleAnalysis,
                    icon: "chart.bar.fill",
                    label: "课表分析"
                )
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
            .padding(.top, AppTheme.Spacing.md)
        }
    }

    @ViewBuilder
    private func aiTabButton(tab: AITab, icon: String, label: String) -> some View {
        Button {
            withAnimation(AppTheme.Animation.springSnappy) {
                selectedTab = tab
            }
            HapticManager.shared.selectionChanged()
        } label: {
            HStack(spacing: AppTheme.Spacing.xs) {
                Image(systemName: icon)
                    .font(AppTheme.Typography.caption())
                Text(label)
                    .font(AppTheme.Typography.cardTitle())
            }
            .foregroundStyle(
                selectedTab == tab
                    ? AppTheme.Colors.background
                    : AppTheme.Colors.textSecondary
            )
            .padding(.vertical, AppTheme.Spacing.sm)
            .padding(.horizontal, AppTheme.Spacing.sm)
            .background {
                if selectedTab == tab {
                    AppTheme.Gradients.amberAccent
                } else {
                    Color.clear
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sharp))
        }
        .accessibilityLabel(label)
        .accessibilityAddTraits(selectedTab == tab ? .isSelected : [])
    }

    // MARK: - Tab Content

    @ViewBuilder
    private var aiTabContent: some View {
        switch selectedTab {
        case .courseGenerator:
            CourseGeneratorView(keychain: keychain)
        case .courseSummary:
            CourseSummaryView(keychain: keychain)
        case .scheduleAnalysis:
            ScheduleAnalysisView(keychain: keychain)
        }
    }
}

// MARK: - AI Tab

enum AITab: String, CaseIterable, Sendable {
    case courseGenerator
    case courseSummary
    case scheduleAnalysis
}

// MARK: - Preview

#Preview {
    NavigationStack {
        AIChatView(keychain: KeychainService())
    }
    .modelContainer(PreviewData.container)
}
