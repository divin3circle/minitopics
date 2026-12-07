import Fluent

struct CreateProjectedState: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.schema(ProjectedState.schema)
            .id()
            .field(
                ProjectedState.FieldKeys.topic,
                .uuid,
                .required,
                .references(IndexedTopic.schema, .id, onDelete: .cascade)
            )
            .field(ProjectedState.FieldKeys.topicId, .string, .required)
            .field(ProjectedState.FieldKeys.entityKey, .string, .required)
            .field(ProjectedState.FieldKeys.lastUpdatedSequence, .int64, .required)
            .field(ProjectedState.FieldKeys.lastConsensusTimestamp, .string, .required)
            .field(ProjectedState.FieldKeys.stateJSON, .json, .required)
            .unique(on: ProjectedState.FieldKeys.topic, ProjectedState.FieldKeys.entityKey)
            .create()
    }

    func revert(on database: any Database) async throws {
        try await database.schema(ProjectedState.schema).delete()
    }
}
