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

/// Migration plan for evolving the data model across versions.
/// Add migration stages here when schema changes are needed.
enum CurriculumMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] = [
        CurriculumSchemaV1.self,
    ]

    static let stages: [MigrationStage] = []
}
