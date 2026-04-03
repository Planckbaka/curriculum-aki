import SwiftUI
import SwiftData

/// Exam add/edit form.
struct ExamEditView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = ExamViewModel()

    let exam: Exam?

    @Query(filter: #Predicate<Semester> { $0.isCurrent == true })
    private var currentSemesters: [Semester]

    @Query(sort: \Course.name)
    private var courses: [Course]

    @State private var selectedCourseID: UUID?

    var body: some View {
        editForm
            .navigationTitle(exam == nil ? "添加考试" : "编辑考试")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .errorBanner($viewModel.errorMessage)
            .onAppear { setupForm() }
    }

    private var currentSemester: Semester? {
        currentSemesters.first
    }
}

// MARK: - Setup

extension ExamEditView {
    private func setupForm() {
        if let exam {
            viewModel.populate(from: exam)
            selectedCourseID = exam.course?.id
        } else {
            viewModel.resetForm()
        }
    }
}

// MARK: - Content

extension ExamEditView {
    private var editForm: some View {
        Form {
            nameSection
            dateTimeSection
            locationSection
            courseLinkSection
            notesSection
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.Colors.background)
    }

    private var nameSection: some View {
        Section {
            TextField("考试名称", text: $viewModel.name)
                .accessibilityLabel("考试名称")
        } header: {
            Text("基本信息")
                .font(AppTheme.Typography.caption())
        }
        .listRowBackground(AppTheme.Colors.surface)
    }

    private var dateTimeSection: some View {
        Section {
            DatePicker("考试日期", selection: $viewModel.examDate, displayedComponents: .date)
                .accessibilityLabel("考试日期")

            HStack {
                Text("开始时间")
                Spacer()
                TimePickerView(hour: $viewModel.startHour, minute: $viewModel.startMinute)
            }

            HStack {
                Text("结束时间")
                Spacer()
                TimePickerView(hour: $viewModel.endHour, minute: $viewModel.endMinute)
            }
        } header: {
            Text("日期和时间")
                .font(AppTheme.Typography.caption())
        }
        .listRowBackground(AppTheme.Colors.surface)
    }

    private var locationSection: some View {
        Section {
            TextField("考场", text: $viewModel.location)
                .accessibilityLabel("考场")
            TextField("座位号", text: $viewModel.seatNumber)
                .accessibilityLabel("座位号")
        } header: {
            Text("地点")
                .font(AppTheme.Typography.caption())
        }
        .listRowBackground(AppTheme.Colors.surface)
    }

    private var courseLinkSection: some View {
        Section {
            Picker("关联课程", selection: $selectedCourseID) {
                Text("无").tag(nil as UUID?)
                ForEach(courses) { course in
                    Text(course.name).tag(course.id as UUID?)
                }
            }
            .accessibilityLabel("关联课程")
        } header: {
            Text("关联课程（可选）")
                .font(AppTheme.Typography.caption())
        }
        .listRowBackground(AppTheme.Colors.surface)
    }

    private var notesSection: some View {
        Section {
            TextField("备注", text: $viewModel.notes, axis: .vertical)
                .lineLimit(3...6)
                .accessibilityLabel("备注")
        } header: {
            Text("备注")
                .font(AppTheme.Typography.caption())
        }
        .listRowBackground(AppTheme.Colors.surface)
    }
}

// MARK: - Toolbar

extension ExamEditView {
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button("取消") {
                dismiss()
            }
            Button("保存") {
                saveExam()
            }
            .disabled(!viewModel.isFormValid)
        }
    }
}

// MARK: - Save

extension ExamEditView {
    private func saveExam() {
        do {
            let linkedCourse = courses.first { $0.id == selectedCourseID }

            if let exam {
                exam.course = linkedCourse
                try viewModel.updateExam(exam, context: modelContext)
            } else {
                try viewModel.saveExam(course: linkedCourse, context: modelContext)
            }
            dismiss()
        } catch {
            viewModel.errorMessage = error.localizedDescription
        }
    }
}

// MARK: - TimePickerView

/// Simple hour/minute picker for exam times.
private struct TimePickerView: View {
    @Binding var hour: Int
    @Binding var minute: Int

    var body: some View {
        HStack(spacing: AppTheme.Spacing.xs) {
            Picker("时", selection: $hour) {
                ForEach(0...23, id: \.self) { h in
                    Text("\(h)").tag(h)
                }
            }
            .pickerStyle(.menu)
            .frame(width: 60)

            Text(":")

            Picker("分", selection: $minute) {
                ForEach([0, 15, 30, 45], id: \.self) { m in
                    Text(String(format: "%02d", m)).tag(m)
                }
            }
            .pickerStyle(.menu)
            .frame(width: 60)
        }
        .font(AppTheme.Typography.caption())
    }
}

#Preview("Add Exam") {
    NavigationStack {
        ExamEditView(exam: nil)
            .modelContainer(PreviewData.container)
    }
}
