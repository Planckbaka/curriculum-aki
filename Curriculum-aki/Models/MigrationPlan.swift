import SwiftData

/// Version 1 schema for the Curriculum app data model.
enum CurriculumSchemaV1: VersionedSchema {
    static var versionIdentifier = Schema.Version(1, 0, 0)

    static let models: [any PersistentModel.Type] = [
        Course.self,
        ScheduleItem.self,
        Semester.self,
    ]
}

/// Version 2 schema: adds AI conversation persistence models.
enum CurriculumSchemaV2: VersionedSchema {
    static var versionIdentifier = Schema.Version(2, 0, 0)

    static let models: [any PersistentModel.Type] = [
        Course.self,
        ScheduleItem.self,
        Semester.self,
        AIConversation.self,
        AIChatMessage.self,
    ]
}

/// Version 3 schema: adds Exam model for exam schedule management.
enum CurriculumSchemaV3: VersionedSchema {
    static var versionIdentifier = Schema.Version(3, 0, 0)

    static let models: [any PersistentModel.Type] = [
        Course.self,
        ScheduleItem.self,
        Semester.self,
        AIConversation.self,
        AIChatMessage.self,
        Exam.self,
    ]
}

/// Version 4 schema: adds Attendance model for course attendance tracking.
enum CurriculumSchemaV4: VersionedSchema {
    static var versionIdentifier = Schema.Version(4, 0, 0)

    static let models: [any PersistentModel.Type] = [
        Course.self,
        ScheduleItem.self,
        Semester.self,
        AIConversation.self,
        AIChatMessage.self,
        Exam.self,
        Attendance.self,
    ]
}

/// Migration plan for evolving the data model across versions.
/// Adding new model types is a lightweight migration that SwiftData
/// handles automatically -- no manual stages needed.
enum CurriculumMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] = [
        CurriculumSchemaV1.self,
        CurriculumSchemaV2.self,
        CurriculumSchemaV3.self,
        CurriculumSchemaV4.self,
    ]

    static let stages: [MigrationStage] = []
}
