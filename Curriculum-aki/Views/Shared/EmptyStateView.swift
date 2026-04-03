import SwiftUI

/// HSR-themed empty state component for displaying placeholder content
/// when no data is available.
///
/// Provides a centered layout with DiamondShape decoration, SF Symbol icon,
/// title, description, and an optional action button.
///
/// Usage:
/// ```swift
/// // Using config preset
/// EmptyStateView(config: .noCourses)
///
/// // Using custom parameters
/// EmptyStateView(
///     icon: "star",
///     title: "No Favorites",
///     description: "Add some items to favorites"
/// )
///
/// // With action button
/// EmptyStateView(
///     icon: "book.closed",
///     title: "No Courses",
///     description: "Add your first course",
///     action: { showAddCourse = true },
///     actionTitle: "添加课程"
/// )
/// ```
@MainActor
struct EmptyStateView: View {
    let icon: String
    let title: String
    let description: String
    var action: (() -> Void)?
    var actionTitle: String

    // MARK: - Convenience Initializer (Config Preset)

    init(config: EmptyStateConfig, action: (() -> Void)? = nil, actionTitle: String = "") {
        self.icon = config.icon
        self.title = config.title
        self.description = config.description
        self.action = action
        self.actionTitle = actionTitle
    }

    // MARK: - Full Initializer

    init(
        icon: String,
        title: String,
        description: String,
        action: (() -> Void)? = nil,
        actionTitle: String = ""
    ) {
        self.icon = icon
        self.title = title
        self.description = description
        self.action = action
        self.actionTitle = actionTitle
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: AppTheme.Spacing.lg) {
            Spacer()

            diamondDecoration

            iconSection

            textSection

            if action != nil {
                actionButton
            }

            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, AppTheme.Spacing.xl)
    }

    // MARK: - Subviews

    private var diamondDecoration: some View {
        DiamondShape()
            .stroke(AppTheme.Colors.accent.opacity(0.6), lineWidth: 1.5)
            .frame(width: 40, height: 40)
            .rotationEffect(.degrees(15))
    }

    private var iconSection: some View {
        ZStack {
            // Subtle sparkle dots around the icon
            sparkleDot(at: CGPoint(x: -28, y: -20), size: 3)
            sparkleDot(at: CGPoint(x: 24, y: -24), size: 2.5)
            sparkleDot(at: CGPoint(x: -22, y: 18), size: 2)
            sparkleDot(at: CGPoint(x: 30, y: 14), size: 2.5)

            Image(systemName: icon)
                .font(.system(size: 48))
                .foregroundStyle(AppTheme.Colors.accent)
                .modifier(AppTheme.Shadows.amberGlow())
        }
        .frame(width: 80, height: 80)
    }

    private var textSection: some View {
        VStack(spacing: AppTheme.Spacing.sm) {
            Text(title)
                .font(AppTheme.Typography.sectionTitle())
                .foregroundStyle(AppTheme.Colors.textPrimary)

            Text(description)
                .font(AppTheme.Typography.body())
                .foregroundStyle(AppTheme.Colors.textSecondary)
                .multilineTextAlignment(.center)
        }
    }

    private var actionButton: some View {
        Button {
            HapticManager.shared.buttonTap()
            action?()
        } label: {
            Text(actionTitle)
                .font(AppTheme.Typography.cardTitle())
                .foregroundStyle(AppTheme.Colors.background)
                .padding(.horizontal, AppTheme.Spacing.xl)
                .padding(.vertical, AppTheme.Spacing.md)
                .background(AppTheme.Gradients.amberAccent)
                .clipShape(Capsule())
        }
        .padding(.top, AppTheme.Spacing.sm)
    }

    // MARK: - Helpers

    private func sparkleDot(at offset: CGPoint, size: CGFloat) -> some View {
        DiamondShape()
            .fill(AppTheme.Colors.accent.opacity(0.3))
            .frame(width: size, height: size)
            .offset(x: offset.x, y: offset.y)
    }
}

// MARK: - Empty State Config Presets

/// Preset configurations for common empty state scenarios.
enum EmptyStateConfig: Sendable {
    case noCourses
    case noSemesters
    case noSchedule
    case noSearchResults

    var icon: String {
        switch self {
        case .noCourses: "book.closed"
        case .noSemesters: "calendar.badge.plus"
        case .noSchedule: "calendar"
        case .noSearchResults: "magnifyingglass"
        }
    }

    var title: String {
        switch self {
        case .noCourses: "暂无课程"
        case .noSemesters: "暂无学期"
        case .noSchedule: "本周无课程"
        case .noSearchResults: "未找到结果"
        }
    }

    var description: String {
        switch self {
        case .noCourses: "点击右上角 + 添加第一门课程"
        case .noSemesters: "创建一个学期来开始管理课表"
        case .noSchedule: "这周没有安排课程"
        case .noSearchResults: "请尝试其他搜索条件"
        }
    }
}

// MARK: - Preview

#Preview("Empty State — All Presets") {
    ScrollView {
        VStack(spacing: AppTheme.Spacing.xl) {
            EmptyStateView(config: .noCourses)

            AppTheme.Gradients.neonSeparator
                .frame(height: 1)

            EmptyStateView(config: .noSemesters)

            AppTheme.Gradients.neonSeparator
                .frame(height: 1)

            EmptyStateView(config: .noSchedule)

            AppTheme.Gradients.neonSeparator
                .frame(height: 1)

            EmptyStateView(config: .noSearchResults)

            AppTheme.Gradients.neonSeparator
                .frame(height: 1)

            EmptyStateView(
                icon: "book.closed",
                title: "暂无课程",
                description: "点击下方按钮添加你的第一门课程",
                action: {},
                actionTitle: "添加课程"
            )
        }
    }
    .background(AppTheme.Colors.background)
}
