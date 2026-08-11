import Foundation
import SwiftData

enum OperomeSchemaV1: VersionedSchema {
    static var versionIdentifier = Schema.Version(1, 0, 0)

    static var models: [any PersistentModel.Type] {
        [
            SurgicalCase.self,
            CaseAttachment.self,
            Consultant.self,
            ProcedureTemplate.self,
            AppPreferences.self
        ]
    }
}

enum OperomeMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [OperomeSchemaV1.self]
    }

    static var stages: [MigrationStage] { [] }
}
