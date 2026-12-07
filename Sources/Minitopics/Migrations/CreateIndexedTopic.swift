import Fluent

struct CreateIndexedTopic: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.schema(IndexedTopic.schema)
        .id()
        .field(IndexedTopic.FieldKeys.topicId, .string, .required)
        .field(IndexedTopic.FieldKeys.network, .string, .required)
        .field(IndexedTopic.FieldKeys.name, .string, .required)
        .field(IndexedTopic.FieldKeys.projectionMode, .string, .required)
        .field(IndexedTopic.FieldKeys.primaryKeyField, .string)
        .field(IndexedTopic.FieldKeys.status, .string, .required)
        .field(IndexedTopic.FieldKeys.lastIndexedSequence, .int64, .required)
        .field(IndexedTopic.FieldKeys.errorMessage, .string)
        .field(IndexedTopic.FieldKeys.lastSyncedAt, .datetime)
        .field(IndexedTopic.FieldKeys.createdAt, .datetime)
        .unique(on: IndexedTopic.FieldKeys.topicId, IndexedTopic.FieldKeys.network)
        .create()
    }

    func revert(on database: any Database) async throws {
        try await database.schema(IndexedTopic.schema).delete()
    }
}
