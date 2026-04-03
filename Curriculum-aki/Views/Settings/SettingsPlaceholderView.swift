import SwiftUI
import SwiftData

/// Main settings view with semester management, notifications, and course list.
struct SettingsPlaceholderView: View {
    let keychain: KeychainService

    @AppStorage(AppConstants.NotificationKeys.enabled)
    private var notificationsEnabled = false

    @AppStorage(AppConstants.NotificationKeys.reminderMinutes)
    private var reminderMinutes = AppConstants.defaultReminderMinutes

    @State private var showPermissionAlert = false

    @Query(filter: #Predicate<Semester> { $0.isCurrent == true })
    private var currentSemesters: [Semester]

    @Query(sort: \Course.name)
    private var courses: [Course]

    var body: some View {
        settingsContent
            .navigationTitle("设置")
            .alert("通知权限", isPresented: $showPermissionAlert) {
                Button("去设置", role: nil) {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("请在系统设置中开启通知权限")
            }
    }

    private var currentSemester: Semester? {
        currentSemesters.first
    }
}

// MARK: - Content

extension SettingsPlaceholderView {
    private var settingsContent: some View {
        List {
            aiConfigSection
            notificationSection
            examSection
            statisticsSection
            semesterSection
            courseManagementSection
            dataManagementSection
            aboutSection
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.Colors.background)
    }
}

// MARK: - Sections

extension SettingsPlaceholderView {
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

    private var notificationSection: some View {
        Section {
            Toggle("课前提醒", isOn: $notificationsEnabled)
                .tint(AppTheme.Colors.accent)
                .foregroundStyle(AppTheme.Colors.textPrimary)
                .onChange(of: notificationsEnabled) { _, newValue in
                    handleNotificationToggle(newValue)
                }

            if notificationsEnabled {
                Picker("提前时间", selection: $reminderMinutes) {
                    ForEach(AppConstants.reminderOptions, id: \.self) { minutes in
                        Text("\(minutes) 分钟").tag(minutes)
                    }
                }
                .foregroundStyle(AppTheme.Colors.textPrimary)
                .onChange(of: reminderMinutes) {
                    rescheduleNotifications()
                }
            }
        } header: {
            Text("通知")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
        .listRowBackground(AppTheme.Colors.surface)
    }

    private var examSection: some View {
        Section {
            NavigationLink {
                ExamListView()
            } label: {
                Label("考试日程", systemImage: "doc.text.magnifyingglass")
                    .foregroundStyle(AppTheme.Colors.textPrimary)
            }
            .listRowBackground(AppTheme.Colors.surface)
        } header: {
            Text("考试")
                .font(AppTheme.Typography.caption())
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
    }

    private var statisticsSection: some View {
        Section {
            NavigationLink {
                StatisticsPanelView()
            } label: {
                Label("课程统计", systemImage: "chart.bar")
                    .foregroundStyle(AppTheme.Colors.textPrimary)
            }
            .listRowBackground(AppTheme.Colors.surface)
        } header: {
            Text("统计")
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
                Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "未知")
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

// MARK: - Notification Handling

extension SettingsPlaceholderView {
    private func handleNotificationToggle(_ enabled: Bool) {
        Task {
            let service = NotificationService()
            if enabled {
                let granted = await service.requestPermission()
                if !granted {
                    notificationsEnabled = false
                    showPermissionAlert = true
                    return
                }
                rescheduleNotifications()
            } else {
                await service.cancelAll()
            }
        }
    }

    private func rescheduleNotifications() {
        guard notificationsEnabled, let semester = currentSemester else { return }
        let currentWeek = Date().weekNumber(since: semester.startDate) ?? 1

        // Convert schedule items to Sendable structs for actor boundary
        let reminderItems: [ScheduleReminderItem] = courses.flatMap { course in
            course.scheduleItems
                .filter { item in
                    item.startWeek <= currentWeek &&
                    item.endWeek >= currentWeek &&
                    ConflictDetector.weekTypeActive(item.weekType, forWeek: currentWeek)
                }
                .map { item in
                    ScheduleReminderItem(
                        id: item.id,
                        weekday: item.weekday,
                        startHour: item.startHour,
                        startMinute: item.startMinute,
                        courseName: course.name,
                        courseLocation: course.location
                    )
                }
        }

        Task {
            let service = NotificationService()
            await service.scheduleWeeklyReminders(
                semesterStart: semester.startDate,
                semesterTotalWeeks: semester.totalWeeks,
                scheduleItems: reminderItems,
                currentWeek: currentWeek,
                minutesBefore: reminderMinutes
            )
        }
    }
}

#Preview {
    NavigationStack {
        SettingsPlaceholderView(keychain: KeychainService())
            .modelContainer(PreviewData.container)
    }
}
