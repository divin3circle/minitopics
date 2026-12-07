import Fluent

struct CreateIndexedMessage: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.schema(IndexedMessage.schema)
            .id()
            .field(
                IndexedMessage.FieldKeys.topic,
                .uuid,
                .required,
                .references(IndexedTopic.schema, .id, onDelete: .cascade)
            )
            .field(IndexedMessage.FieldKeys.topicID, .string, .required)
            .field(IndexedMessage.FieldKeys.sequenceNumber, .int64, .required)
            .field(IndexedMessage.FieldKeys.consensusTimestamp, .string, .required)
            .field(IndexedMessage.FieldKeys.payerAccountId, .string, .required)
            .field(IndexedMessage.FieldKeys.runningHash, .string, .required)
            .field(IndexedMessage.FieldKeys.rawBase64, .string, .required)
            .field(IndexedMessage.FieldKeys.decodedJSON, .json)
            .field(IndexedMessage.FieldKeys.isValidJSON, .bool, .required)
            .unique(on: IndexedMessage.FieldKeys.topic, IndexedMessage.FieldKeys.sequenceNumber)
            .create()
    }

    func revert(on database: any Database) async throws {
        try await database.schema(IndexedMessage.schema).delete()
    }
}
