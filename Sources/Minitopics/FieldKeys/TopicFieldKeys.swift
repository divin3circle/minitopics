import Foundation
import Fluent

extension IndexedTopic {
    struct FieldKeys {
        static var topicId: FieldKey { "topic_id"}
        static var network: FieldKey { "network" }
        static var name: FieldKey { "name" }
        static var projectionMode: FieldKey { "projection_mode" }
        static var primaryKeyField: FieldKey { "primary_key_field" }
        static var status: FieldKey { "status" }
        static var lastIndexedSequence: FieldKey { "last_indexed_sequence" }
        static var errorMessage: FieldKey { "error_message" }
        static var lastSyncedAt: FieldKey { "last_synced_at" }
        static var createdAt: FieldKey { "created_at" }
    }
}
