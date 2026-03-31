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

/// Migration plan for evolving the data model across versions.
/// Adding new model types (AIConversation, AIChatMessage) is a lightweight
/// migration that SwiftData handles automatically -- no manual stages needed.
enum CurriculumMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] = [
        CurriculumSchemaV1.self,
        CurriculumSchemaV2.self,
    ]

    static let stages: [MigrationStage] = []
}
