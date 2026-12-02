import Foundation
import Fluent

extension ProjectedState {
    struct FieldKeys {
        static var topic: FieldKey { "topic_uuid" }
        static var topicId: FieldKey { "topic_id" }
        static var entityKey: FieldKey { "entity_key" }
        static var lastUpdatedSequence: FieldKey { "last_updated_sequence" }
        static var lastConsensusTimestamp: FieldKey { "last_consensus_timestamp" }
        static var stateJSON: FieldKey { "state_json" }
    }
}
