import SwiftUI
import SwiftData

/// Wrapper that displays the real schedule view.
/// Named SchedulePlaceholderView for backwards compatibility with existing navigation.
struct SchedulePlaceholderView: View {
    var body: some View {
        ScheduleView()
    }
}

#Preview {
    NavigationStack {
        SchedulePlaceholderView()
            .modelContainer(PreviewData.container)
    }
}
