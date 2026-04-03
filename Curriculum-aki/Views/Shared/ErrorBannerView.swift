import SwiftUI

// MARK: - Banner Style

/// Style variants for the error banner, each with distinct color and icon.
enum BannerStyle: Sendable {
    case error
    case warning
    case success

    var icon: String {
        switch self {
        case .error: "xmark.circle"
        case .warning: "exclamationmark.triangle"
        case .success: "checkmark.circle"
        }
    }

    var tintColor: Color {
        switch self {
        case .error: AppTheme.Colors.error
        case .warning: AppTheme.Colors.warning
        case .success: AppTheme.Colors.success
        }
    }

    var textColor: Color {
        switch self {
        case .error: AppTheme.Colors.textPrimary
        case .warning, .success: AppTheme.Colors.background
        }
    }
}

// MARK: - ErrorBannerView

/// A banner that slides in from the top, displays a message, and auto-dismisses after 3 seconds.
struct ErrorBannerView: View {
    let message: String
    let style: BannerStyle
    @Binding var isVisible: Bool

    var body: some View {
        if isVisible {
            HStack(spacing: AppTheme.Spacing.sm) {
                Image(systemName: style.icon)
                    .font(AppTheme.Typography.cardTitle())
                    .foregroundStyle(style.textColor)

                Text(message)
                    .font(AppTheme.Typography.caption())
                    .foregroundStyle(style.textColor)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)

                Spacer()
            }
            .padding(.horizontal, AppTheme.Spacing.lg)
            .padding(.vertical, AppTheme.Spacing.md)
            .background(.ultraThinMaterial)
            .background(style.tintColor.opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.CornerRadius.standard))
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.CornerRadius.standard)
                    .stroke(style.tintColor.opacity(0.4), lineWidth: 1)
            )
            .padding(.horizontal, AppTheme.Spacing.lg)
            .transition(.move(edge: .top).combined(with: .opacity))
            .onAppear {
                switch style {
                case .error: HapticManager.shared.error()
                case .warning: HapticManager.shared.warning()
                case .success: HapticManager.shared.success()
                }
                scheduleDismiss()
            }
        }
    }

    private func scheduleDismiss() {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(3))
            withAnimation(AppTheme.Animation.standardEase) {
                isVisible = false
            }
        }
    }
}

// MARK: - ErrorBannerModifier

/// Convenience ViewModifier that binds to a `String?` errorMessage.
/// When the message becomes non-nil the banner appears; after auto-dismiss the message is cleared.
struct ErrorBannerModifier: ViewModifier {
    @Binding var message: String?
    var style: BannerStyle

    private var isVisible: Binding<Bool> {
        Binding(
            get: { message != nil },
            set: { showing in
                if !showing { message = nil }
            }
        )
    }

    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            if let msg = message {
                ErrorBannerView(
                    message: msg,
                    style: style,
                    isVisible: isVisible
                )
                .padding(.top, AppTheme.Spacing.md)
                .animation(AppTheme.Animation.standardEase, value: message)
            }
        }
    }
}

extension View {
    /// Attaches an error banner that appears when `message` becomes non-nil.
    func errorBanner(_ message: Binding<String?>, style: BannerStyle = .error) -> some View {
        modifier(ErrorBannerModifier(message: message, style: style))
    }
}

// MARK: - Preview

#Preview("Error Banner - Error") {
    @Previewable @State var visible = true
    ZStack {
        AppTheme.Colors.background.ignoresSafeArea()
        ErrorBannerView(
            message: "课程名称不能为空",
            style: .error,
            isVisible: $visible
        )
        .padding(.top, 60)
    }
}

#Preview("Error Banner - Warning") {
    @Previewable @State var visible = true
    ZStack {
        AppTheme.Colors.background.ignoresSafeArea()
        ErrorBannerView(
            message: "存在时间冲突，请检查课程安排",
            style: .warning,
            isVisible: $visible
        )
        .padding(.top, 60)
    }
}

#Preview("Error Banner - Success") {
    @Previewable @State var visible = true
    ZStack {
        AppTheme.Colors.background.ignoresSafeArea()
        ErrorBannerView(
            message: "保存成功",
            style: .success,
            isVisible: $visible
        )
        .padding(.top, 60)
    }
}

#Preview("Error Banner - Modifier") {
    @Previewable @State var errorMessage: String? = "数据库未初始化"
    NavigationStack {
        Text("Content")
            .foregroundStyle(AppTheme.Colors.textPrimary)
            .errorBanner($errorMessage)
    }
    .background(AppTheme.Colors.background)
}
