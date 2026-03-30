import SwiftUI

struct SchedulePlaceholderView: View {
    var body: some View {
        ContentUnavailableView(
            "课表视图",
            systemImage: "calendar",
            description: Text("课表功能将在后续版本中实现")
        )
    }
}

#Preview {
    NavigationStack {
        SchedulePlaceholderView()
    }
}
