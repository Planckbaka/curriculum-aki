import SwiftUI

struct AIPlaceholderView: View {
    var body: some View {
        ContentUnavailableView(
            "AI 助手",
            systemImage: "sparkles",
            description: Text("AI 功能将在后续版本中实现")
        )
    }
}

#Preview {
    NavigationStack {
        AIPlaceholderView()
    }
}
