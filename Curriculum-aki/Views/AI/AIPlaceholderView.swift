import SwiftUI

/// HSR-themed placeholder for the AI features tab (phase 1).
struct AIPlaceholderView: View {
    var body: some View {
        VStack(spacing: AppTheme.Spacing.xl) {
            Spacer()

            // Decorative hexagon with violet glow
            HexagonShape()
                .fill(AppTheme.Colors.secondary.opacity(0.15))
                .overlay(
                    HexagonShape()
                        .stroke(AppTheme.Colors.secondary.opacity(0.4), lineWidth: 1)
                )
                .overlay(
                    Image(systemName: "sparkles")
                        .font(AppTheme.Typography.heroTitle())
                        .foregroundStyle(AppTheme.Colors.secondary)
                )
                .frame(width: 80, height: 80)
                .modifier(AppTheme.Shadows.violetGlow())

            VStack(spacing: AppTheme.Spacing.sm) {
                Text("AI 助手")
                    .font(AppTheme.Typography.sectionTitle())
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                Text("AI 功能将在后续版本中实现")
                    .font(AppTheme.Typography.body())
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    NavigationStack {
        AIPlaceholderView()
            .background(AppTheme.Colors.background)
    }
}
