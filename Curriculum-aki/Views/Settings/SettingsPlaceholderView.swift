import SwiftUI
import SwiftData

/// Main settings view with semester management and course list.
struct SettingsPlaceholderView: View {
    var body: some View {
        settingsContent
            .navigationTitle("设置")
    }

    private var settingsContent: some View {
        List {
            semesterSection
            courseManagementSection
            aboutSection
        }
    }

    private var semesterSection: some View {
        Section {
            NavigationLink {
                SemesterListView()
            } label: {
                Label("学期管理", systemImage: "calendar.badge.clock")
            }
        } header: {
            Text("学期")
        }
    }

    private var courseManagementSection: some View {
        Section {
            NavigationLink {
                CourseListView()
            } label: {
                Label("课程管理", systemImage: "book")
            }
        } header: {
            Text("课程")
        }
    }

    private var aboutSection: some View {
        Section {
            HStack {
                Text("版本")
                Spacer()
                Text("1.0.0")
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("关于")
        }
    }
}

#Preview {
    NavigationStack {
        SettingsPlaceholderView()
            .modelContainer(PreviewData.container)
    }
}
