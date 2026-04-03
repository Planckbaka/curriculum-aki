import SwiftUI
import SwiftData

/// List of all courses with search and swipe-to-delete.
struct CourseListView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var editingCourse: Course?
    @State private var courseToDelete: Course?
    @State private var showDeleteConfirmation = false
    @State private var showAddCourse = false
    @State private var searchText = ""

    @Query(filter: #Predicate<Semester> { $0.isCurrent == true })
    private var currentSemesters: [Semester]

    @Query(sort: \Course.name)
    private var courses: [Course]

    var body: some View {
        courseList
            .navigationTitle("课程列表")
            .toolbar { toolbarContent }
            .searchable(text: $searchText, prompt: "搜索课程、教师或教室")
            .sheet(item: $editingCourse) { course in
                NavigationStack {
                    CourseEditView(course: course)
                }
            }
            .sheet(isPresented: $showAddCourse) {
                NavigationStack {
                    CourseEditView(course: nil)
                }
            }
            .alert("删除课程", isPresented: $showDeleteConfirmation) {
                Button("取消", role: .cancel) {}
                Button("删除", role: .destructive) {
                    if let course = courseToDelete {
                        HapticManager.shared.heavyAction()
                        withAnimation(AppTheme.Animation.spring) {
                            modelContext.delete(course)
                        }
                        courseToDelete = nil
                    }
                }
            } message: {
                if let course = courseToDelete {
                    Text("确定要删除「\(course.name)」吗？此操作不可撤销。")
                }
            }
    }

    private var currentSemester: Semester? {
        currentSemesters.first
    }

    private var filteredCourses: [Course] {
        let semesterFiltered: [Course]
        if let semester = currentSemester {
            semesterFiltered = courses.filter { $0.semester?.id == semester.id }
        } else {
            semesterFiltered = courses
        }

        let query = searchText.trimmingCharacters(in: .whitespaces).lowercased()
        guard !query.isEmpty else { return semesterFiltered }

        return semesterFiltered.filter { course in
            course.name.lowercased().contains(query) ||
            course.instructor.lowercased().contains(query) ||
            course.location.lowercased().contains(query)
        }
    }
}

// MARK: - Content

extension CourseListView {
    private var courseList: some View {
        Group {
            if filteredCourses.isEmpty {
                emptyState
            } else {
                courseRows
            }
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        if !query.isEmpty {
            EmptyStateView(config: .noSearchResults)
        } else {
            EmptyStateView(config: .noCourses)
        }
    }

    private var courseRows: some View {
        List {
            ForEach(filteredCourses) { course in
                courseRow(course)
            }
            .onDelete(perform: deleteCourses)
            .listRowBackground(AppTheme.Colors.surface)
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.Colors.background)
    }

    private func courseRow(_ course: Course) -> some View {
        Button {
            HapticManager.shared.buttonTap()
            editingCourse = course
        } label: {
            HStack(spacing: AppTheme.Spacing.md) {
                HexagonShape()
                    .fill(Color(hex: course.colorHex))
                    .frame(width: 12, height: 12)

                VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
                    Text(course.name)
                        .font(AppTheme.Typography.cardTitle())
                        .foregroundStyle(AppTheme.Colors.textPrimary)
                    courseSubtitle(course)
                }

                Spacer()

                Text("\(course.scheduleItems.count) 个时段")
                    .font(AppTheme.Typography.badge())
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            }
        }
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                courseToDelete = course
                showDeleteConfirmation = true
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(course.name), \(course.scheduleItems.count) 个时段")
    }

    private func courseSubtitle(_ course: Course) -> some View {
        HStack(spacing: AppTheme.Spacing.sm) {
            if !course.instructor.isEmpty {
                Label(course.instructor, systemImage: "person")
                    .font(AppTheme.Typography.caption())
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            }
            if !course.location.isEmpty {
                Label(course.location, systemImage: "location")
                    .font(AppTheme.Typography.caption())
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            }
        }
    }
}

// MARK: - Toolbar

extension CourseListView {
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                HapticManager.shared.buttonTap()
                showAddCourse = true
            } label: {
                Image(systemName: "plus")
            }
            .accessibilityLabel("添加课程")
        }
    }
}

// MARK: - Delete

extension CourseListView {
    private func deleteCourses(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(filteredCourses[index])
        }
    }
}

#Preview("Course List") {
    NavigationStack {
        CourseListView()
            .modelContainer(PreviewData.container)
    }
}
