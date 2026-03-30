import SwiftUI

struct SettingsPlaceholderView: View {
    var body: some View {
        ContentUnavailableView(
            "设置",
            systemImage: "gearshape",
            description: Text("设置功能将在后续版本中实现")
        )
    }
}

#Preview {
    NavigationStack {
        SettingsPlaceholderView()
    }
}
