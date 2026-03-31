import SwiftUI

/// A text view that displays streaming AI response with a typewriter-like effect.
/// Shows a blinking cursor at the end during streaming.
@MainActor
struct StreamingTextView: View {
    let text: String
    let isStreaming: Bool

    @State private var cursorVisible = true

    var body: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            if text.isEmpty && isStreaming {
                waitingIndicator
            } else {
                Text(text)
                    .font(AppTheme.Typography.body())
                    .foregroundStyle(AppTheme.Colors.textPrimary)
                    .textSelection(.enabled)

                if isStreaming {
                    streamingCursor
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Subviews

    private var waitingIndicator: some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            HSRActivityIndicatorView(size: 20)
            Text("AI 正在思考...")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
    }

    private var streamingCursor: some View {
        Text("|")
            .font(AppTheme.Typography.body())
            .foregroundStyle(AppTheme.Colors.secondary)
            .opacity(cursorVisible ? 1.0 : 0.0)
            .animation(
                .easeInOut(duration: 0.5).repeatForever(autoreverses: true),
                value: cursorVisible
            )
            .onAppear { cursorVisible = true }
    }
}

// MARK: - Preview

#Preview("Streaming Text") {
    ScrollView {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.lg) {
            StreamingTextView(
                text: "这是一段流式输出的文本示例，展示 AI 生成内容的打字机效果。",
                isStreaming: true
            )
            .padding()
            .hsrCard()

            StreamingTextView(
                text: "这是一段已经完成生成的文本内容。",
                isStreaming: false
            )
            .padding()
            .hsrCard()

            StreamingTextView(
                text: "",
                isStreaming: true
            )
            .padding()
            .hsrCard()
        }
        .padding()
    }
    .background(AppTheme.Colors.background)
}
