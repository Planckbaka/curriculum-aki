import SwiftUI
import SwiftData

/// Main schedule view with week/day toggle and week selector.
struct ScheduleView: View {
    @State private var viewModel = ScheduleViewModel()
    @State private var selectedCourse: Course?
    @State private var editingCourse: Course?
    @State private var showCourseEdit = false

    @Query(filter: #Predicate<Semester> { $0.isCurrent == true })
    private var currentSemesters: [Semester]

    @Query(sort: \ScheduleItem.weekday)
    private var allScheduleItems: [ScheduleItem]

    var body: some View {
        scheduleContent
            .navigationTitle("课表")
            .toolbar { toolbarContent }
            .sheet(item: $selectedCourse) { course in
                NavigationStack {
                    CourseDetailView(course: course)
                }
            }
            .sheet(item: $editingCourse) { course in
                NavigationStack {
                    CourseEditView(course: course)
                }
            }
            .sheet(isPresented: $showCourseEdit) {
                NavigationStack {
                    CourseEditView(course: nil)
                }
            }
    }

    private var currentSemester: Semester? {
        currentSemesters.first
    }

    private var totalWeeks: Int {
        currentSemester?.totalWeeks ?? AppConstants.defaultSemesterWeeks
    }
}

// MARK: - Content

extension ScheduleView {
    private var scheduleContent: some View {
        VStack(spacing: 0) {
            WeekSelectorView(
                selectedWeek: $viewModel.selectedWeek,
                totalWeeks: totalWeeks
            )
            .padding(.vertical, AppTheme.Spacing.xs)

            displayModePicker

            switch viewModel.displayMode {
            case .week:
                WeekScheduleGridView(
                    scheduleItems: allScheduleItems,
                    selectedWeek: viewModel.selectedWeek,
                    onCourseTap: handleCourseTap,
                    onCourseLongPress: handleCourseLongPress
                )
                .transition(AppTheme.Animation.cardTransition())
            case .day:
                DayScheduleView(
                    items: viewModel.scheduleItems(
                        for: viewModel.selectedDate,
                        from: allScheduleItems
                    ),
                    date: viewModel.selectedDate,
                    onCourseTap: handleCourseTap
                )
                .transition(AppTheme.Animation.cardTransition())
            }
        }
    }

    private var displayModePicker: some View {
        Picker("显示模式", selection: $viewModel.displayMode) {
            ForEach(ScheduleDisplayMode.allCases, id: \.self) { mode in
                Label(mode.displayName, systemImage: mode.systemImage)
                    .tag(mode)
            }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, AppTheme.Spacing.lg)
        .padding(.vertical, AppTheme.Spacing.xs)
        .onChange(of: viewModel.displayMode) { _, _ in
            HapticManager.shared.selectionChanged()
        }
    }
}

// MARK: - Toolbar

extension ScheduleView {
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            if viewModel.displayMode == .day {
                dateNavigationButtons
            }
            Button {
                HapticManager.shared.buttonTap()
                editingCourse = nil
                showCourseEdit = true
            } label: {
                Image(systemName: "plus")
            }
            .accessibilityLabel("添加课程")
        }
    }

    private var dateNavigationButtons: some View {
        Group {
            Button {
                HapticManager.shared.buttonTap()
                withAnimation(AppTheme.Animation.springSnappy) {
                    viewModel.selectedDate = viewModel.selectedDate.adding(days: -1)
                }
            } label: {
                Image(systemName: "chevron.left")
            }
            .accessibilityLabel("前一天")

            Button {
                HapticManager.shared.buttonTap()
                withAnimation(AppTheme.Animation.springSnappy) {
                    viewModel.selectedDate = viewModel.selectedDate.adding(days: 1)
                }
            } label: {
                Image(systemName: "chevron.right")
            }
            .accessibilityLabel("后一天")
        }
    }
}

// MARK: - Handlers

extension ScheduleView {
    private func handleCourseTap(_ item: ScheduleItem) {
        withAnimation(AppTheme.Animation.spring) {
            selectedCourse = item.course
        }
    }

    private func handleCourseLongPress(_ item: ScheduleItem) {
        withAnimation(AppTheme.Animation.spring) {
            editingCourse = item.course
        }
    }
}

#Preview("Schedule View") {
    NavigationStack {
        ScheduleView()
            .modelContainer(PreviewData.container)
    }
}
