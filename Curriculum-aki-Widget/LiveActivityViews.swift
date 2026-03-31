import ActivityKit
import WidgetKit
import SwiftUI

// MARK: - Live Activity Widget UI

/// Provides the Live Activity views for both Lock Screen and Dynamic Island.
///
/// These views are compiled into the widget extension so that the system
/// can render them even when the main app is not running.
struct NextClassLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: NextClassAttributes.self) { context in
            // Lock Screen / Banner view
            lockScreenView(context: context)
        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded region
                DynamicIslandExpandedRegion(.leading) {
                    expandedLeading(context: context)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    expandedTrailing(context: context)
                }
                DynamicIslandExpandedRegion(.center) {
                    expandedCenter(context: context)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    expandedBottom(context: context)
                }
            } compactLeading: {
                compactLeading(context: context)
            } compactTrailing: {
                compactTrailing(context: context)
            } minimal: {
                minimalView(context: context)
            }
        }
    }

    // MARK: - Lock Screen View

    private func lockScreenView(context: ActivityViewContext<NextClassAttributes>) -> some View {
        HStack(spacing: WidgetTheme.Spacing.sm) {
            // Course color accent bar
            RoundedRectangle(cornerRadius: 2)
                .fill(Color(hex: context.attributes.courseColorHex))
                .frame(width: 4)

            VStack(alignment: .leading, spacing: WidgetTheme.Spacing.xs) {
                Text(context.attributes.courseName)
                    .font(WidgetTheme.Typography.cardTitle())
                    .foregroundStyle(WidgetTheme.Colors.textPrimary)
                    .lineLimit(1)

                HStack(spacing: WidgetTheme.Spacing.sm) {
                    if !context.state.location.isEmpty {
                        Label(context.state.location, systemImage: "location.fill")
                            .font(WidgetTheme.Typography.caption())
                            .foregroundStyle(WidgetTheme.Colors.textSecondary)
                    }

                    if !context.state.instructor.isEmpty {
                        Label(context.state.instructor, systemImage: "person.fill")
                            .font(WidgetTheme.Typography.caption())
                            .foregroundStyle(WidgetTheme.Colors.textSecondary)
                    }
                }

                if context.state.isClassInProgress {
                    progressBar(context: context)
                } else {
                    countdownLabel(context: context)
                }
            }

            Spacer()
        }
        .padding(WidgetTheme.Spacing.md)
        .background(WidgetTheme.Colors.surface)
    }

    // MARK: - Dynamic Island: Compact

    private func compactLeading(context: ActivityViewContext<NextClassAttributes>) -> some View {
        HStack(spacing: 4) {
            Image(systemName: "book.fill")
                .font(.caption2)
                .foregroundStyle(Color(hex: context.attributes.courseColorHex))

            Text(context.attributes.courseName)
                .font(.caption)
                .foregroundStyle(WidgetTheme.Colors.textPrimary)
                .lineLimit(1)
        }
    }

    private func compactTrailing(context: ActivityViewContext<NextClassAttributes>) -> some View {
        if context.state.isClassInProgress {
            // Show remaining time while class is in progress
            let end = Date(timeIntervalSince1970: context.state.classEndTime)
            Text(end, style: .timer)
                .font(.caption.monospacedDigit())
                .foregroundStyle(Color(hex: context.attributes.courseColorHex))
        } else {
            // Show countdown to class start
            let start = Date(timeIntervalSince1970: context.state.classStartTime)
            Text(start, style: .timer)
                .font(.caption.monospacedDigit())
                .foregroundStyle(WidgetTheme.Colors.accent)
        }
    }

    // MARK: - Dynamic Island: Minimal

    private func minimalView(context: ActivityViewContext<NextClassAttributes>) -> some View {
        Image(systemName: "book.fill")
            .foregroundStyle(Color(hex: context.attributes.courseColorHex))
    }

    // MARK: - Dynamic Island: Expanded

    private func expandedLeading(context: ActivityViewContext<NextClassAttributes>) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Image(systemName: "book.fill")
                .foregroundStyle(Color(hex: context.attributes.courseColorHex))
                .font(.title3)

            if context.state.isClassInProgress {
                Text("上课中")
                    .font(WidgetTheme.Typography.badge())
                    .foregroundStyle(WidgetTheme.Colors.textSecondary)
            } else {
                Text("即将开始")
                    .font(WidgetTheme.Typography.badge())
                    .foregroundStyle(WidgetTheme.Colors.accent)
            }
        }
    }

    private func expandedTrailing(context: ActivityViewContext<NextClassAttributes>) -> some View {
        VStack(alignment: .trailing, spacing: 2) {
            if context.state.isClassInProgress {
                let end = Date(timeIntervalSince1970: context.state.classEndTime)
                Text(end, style: .timer)
                    .font(.title2.monospacedDigit().bold())
                    .foregroundStyle(WidgetTheme.Colors.textPrimary)
            } else {
                let start = Date(timeIntervalSince1970: context.state.classStartTime)
                Text(start, style: .timer)
                    .font(.title2.monospacedDigit().bold())
                    .foregroundStyle(WidgetTheme.Colors.accent)
            }

            Text(context.state.isClassInProgress ? "剩余时间" : "倒计时")
                .font(WidgetTheme.Typography.badge())
                .foregroundStyle(WidgetTheme.Colors.textSecondary)
        }
    }

    private func expandedCenter(context: ActivityViewContext<NextClassAttributes>) -> some View {
        Text(context.attributes.courseName)
            .font(WidgetTheme.Typography.cardTitle())
            .foregroundStyle(WidgetTheme.Colors.textPrimary)
            .lineLimit(1)
    }

    private func expandedBottom(context: ActivityViewContext<NextClassAttributes>) -> some View {
        VStack(spacing: WidgetTheme.Spacing.xs) {
            HStack(spacing: WidgetTheme.Spacing.sm) {
                if !context.state.location.isEmpty {
                    Label(context.state.location, systemImage: "location.fill")
                        .font(WidgetTheme.Typography.caption())
                        .foregroundStyle(WidgetTheme.Colors.textSecondary)
                }

                if !context.state.instructor.isEmpty {
                    Label(context.state.instructor, systemImage: "person.fill")
                        .font(WidgetTheme.Typography.caption())
                        .foregroundStyle(WidgetTheme.Colors.textSecondary)
                }
            }

            if context.state.isClassInProgress {
                progressBar(context: context)
                    .frame(height: 4)
            }
        }
    }

    // MARK: - Shared Components

    private func progressBar(context: ActivityViewContext<NextClassAttributes>) -> some View {
        let start = context.state.classStartTime
        let end = context.state.classEndTime
        let now = Date().timeIntervalSince1970
        let total = end - start
        let elapsed = now - start
        let progress = total > 0 ? max(0, min(1, elapsed / total)) : 0.0

        return GeometryReader { geometry in
            ZStack(alignment: .leading) {
                // Background track
                RoundedRectangle(cornerRadius: 2)
                    .fill(WidgetTheme.Colors.textSecondary.opacity(0.2))

                // Progress fill
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color(hex: context.attributes.courseColorHex))
                    .frame(width: geometry.size.width * CGFloat(progress))
            }
        }
    }

    private func countdownLabel(context: ActivityViewContext<NextClassAttributes>) -> some View {
        let start = Date(timeIntervalSince1970: context.state.classStartTime)
        return HStack(spacing: WidgetTheme.Spacing.xs) {
            Image(systemName: "clock.fill")
                .foregroundStyle(WidgetTheme.Colors.accent)
                .font(.caption)
            Text(start, style: .relative)
                .font(WidgetTheme.Typography.caption())
                .foregroundStyle(WidgetTheme.Colors.textPrimary)
        }
    }
}
