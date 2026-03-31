import SwiftUI
import SwiftData

/// Main settings view with semester management and course list.
struct SettingsPlaceholderView: View {
    let keychain: KeychainService

    var body: some View {
        settingsContent
            .navigationTitle("设置")
    }

    private var settingsContent: some View {
        List {
            aiConfigSection
            semesterSection
            courseManagementSection
            dataManagementSection
            aboutSection
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.Colors.background)
    }

    private var aiConfigSection: some View {
        Section {
            NavigationLink {
                AIConfigView(keychain: keychain)
            } label: {
                Label("AI 配置", systemImage: "sparkles")
                    .foregroundStyle(AppTheme.Colors.textPrimary)
            }
            .listRowBackground(AppTheme.Colors.surface)
        } header: {
            Text("AI 服务")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
    }

    private var semesterSection: some View {
        Section {
            NavigationLink {
                SemesterListView()
            } label: {
                Label("学期管理", systemImage: "calendar.badge.clock")
                    .foregroundStyle(AppTheme.Colors.textPrimary)
            }
            .listRowBackground(AppTheme.Colors.surface)
        } header: {
            Text("学期")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
    }

    private var courseManagementSection: some View {
        Section {
            NavigationLink {
                CourseListView()
            } label: {
                Label("课程管理", systemImage: "book")
                    .foregroundStyle(AppTheme.Colors.textPrimary)
            }
            .listRowBackground(AppTheme.Colors.surface)
        } header: {
            Text("课程")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
    }

    private var dataManagementSection: some View {
        Section {
            NavigationLink {
                DataManagerView()
            } label: {
                Label("数据管理", systemImage: "arrow.up.arrow.down.circle")
                    .foregroundStyle(AppTheme.Colors.textPrimary)
            }
            .listRowBackground(AppTheme.Colors.surface)
        } header: {
            Text("数据")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
    }

    private var aboutSection: some View {
        Section {
            HStack {
                Text("版本")
                    .foregroundStyle(AppTheme.Colors.textPrimary)
                Spacer()
                Text("1.0.0")
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            }
            .listRowBackground(AppTheme.Colors.surface)
        } header: {
            Text("关于")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
    }
}

#Preview {
    NavigationStack {
        SettingsPlaceholderView(keychain: KeychainService())
            .modelContainer(PreviewData.container)
    }
}
