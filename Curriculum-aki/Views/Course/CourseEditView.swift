import SwiftUI
import SwiftData

/// Course add/edit form with schedule item management.
struct CourseEditView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = CourseViewModel()

    let course: Course?

    @Query(filter: #Predicate<Semester> { $0.isCurrent == true })
    private var currentSemesters: [Semester]

    @Query(sort: \ScheduleItem.weekday)
    private var allScheduleItems: [ScheduleItem]

    var body: some View {
        editForm
            .navigationTitle(course == nil ? "添加课程" : "编辑课程")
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

extension CourseEditView {
    private func setupForm() {
        viewModel.configure(modelContext: modelContext)
        if let course {
            viewModel.populate(from: course)
        } else {
            viewModel.resetForm()
        }
    }
}

// MARK: - Content

extension CourseEditView {
    private var editForm: some View {
        Form {
            nameSection
            colorSection
            scheduleItemsSection
            conflictWarningSection
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.Colors.background)
    }

    private var nameSection: some View {
        Section {
            TextField("课程名称", text: $viewModel.name)
                .accessibilityLabel("课程名称")
            TextField("教师", text: $viewModel.instructor)
                .accessibilityLabel("教师")
            TextField("教室", text: $viewModel.location)
                .accessibilityLabel("教室")
        } header: {
            Text("基本信息")
                .font(AppTheme.Typography.caption())
        }
        .listRowBackground(AppTheme.Colors.surface)
    }

    private var colorSection: some View {
        Section {
            ColorPickerView(selectedHex: $viewModel.colorHex)
        } header: {
            Text("课程颜色")
                .font(AppTheme.Typography.caption())
        }
        .listRowBackground(AppTheme.Colors.surface)
    }

    private var scheduleItemsSection: some View {
        Section {
            ForEach(Array($viewModel.draftScheduleItems.enumerated()), id: \.element.id) { index, $item in
                draftItemRow(item: $item, index: index)
            }
            .onDelete { offsets in
                for index in offsets.sorted().reversed() {
                    viewModel.removeDraftItem(at: index)
                }
            }

            Button {
                viewModel.addDraftItem()
            } label: {
                Label("添加上课时段", systemImage: "plus.circle")
            }
        } header: {
            Text("上课时段 (\(viewModel.draftScheduleItems.count))")
                .font(AppTheme.Typography.caption())
        }
        .listRowBackground(AppTheme.Colors.surface)
    }

    private func draftItemRow(item: Binding<DraftScheduleItem>, index: Int) -> some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.sm) {
            WeekdayPicker(selected: item.weekday)

            TimeRangePicker(
                startHour: item.startHour,
                startMinute: item.startMinute,
                endHour: item.endHour,
                endMinute: item.endMinute
            )

            HStack {
                Picker("周类型", selection: item.weekType) {
                    ForEach(WeekType.allCases, id: \.self) { wt in
                        Text(wt.displayName).tag(wt)
                    }
                }
                .pickerStyle(.segmented)

                HStack(spacing: AppTheme.Spacing.xs) {
                    Text("第")
                    TextField("起始", value: item.startWeek, format: .number)
                        .keyboardType(.numberPad)
                        .frame(width: 36)
                    Text("-")
                    TextField("结束", value: item.endWeek, format: .number)
                        .keyboardType(.numberPad)
                        .frame(width: 36)
                    Text("周")
                }
                .font(AppTheme.Typography.caption())
            }
        }
        .onChange(of: item.wrappedValue) {
            viewModel.checkConflicts(
                draftIndex: index,
                existingItems: existingItemsExcludingSelf,
                currentWeek: 1
            )
        }
    }

    @ViewBuilder
    private var conflictWarningSection: some View {
        if viewModel.hasConflicts {
            Section {
                conflictWarningContent
            } header: {
                Label("时间冲突", systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(AppTheme.Colors.warning)
            }
            .listRowBackground(AppTheme.Colors.surface)
        }
    }

    private var conflictWarningContent: some View {
        VStack(alignment: .leading, spacing: AppTheme.Spacing.xs) {
            ForEach(viewModel.conflictingItems, id: \.id) { item in
                Text("- \(item.course?.name ?? "未知") \(timeRangeText(item))")
                    .font(AppTheme.Typography.badge())
                    .foregroundStyle(AppTheme.Colors.warning)
            }
        }
    }

    private var existingItemsExcludingSelf: [ScheduleItem] {
        guard let course else { return allScheduleItems }
        return allScheduleItems.filter { $0.course?.id != course.id }
    }
}

// MARK: - Toolbar

extension CourseEditView {
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button("取消") {
                HapticManager.shared.buttonTap()
                dismiss()
            }
            Button("保存") {
                saveCourse()
            }
            .disabled(!viewModel.isFormValid)
        }
    }
}

// MARK: - Save

extension CourseEditView {
    private func saveCourse() {
        do {
            if let course {
                try viewModel.updateCourse(course)
            } else {
                try viewModel.saveCourse(semester: currentSemester)
            }
            HapticManager.shared.success()
            dismiss()
        } catch {
            HapticManager.shared.error()
            viewModel.errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Helpers

extension CourseEditView {
    private func timeRangeText(_ item: ScheduleItem) -> String {
        String(format: "%d:%02d-%d:%02d",
               item.startHour, item.startMinute,
               item.endHour, item.endMinute)
    }
}

#Preview("Add Course") {
    NavigationStack {
        CourseEditView(course: nil)
            .modelContainer(PreviewData.container)
    }
}
