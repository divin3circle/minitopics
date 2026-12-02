import Foundation
import Fluent

extension IndexedMessage {
    struct FieldKeys {
        static var topic: FieldKey { "topic_uuid"}
        static var topicID: FieldKey { "topic_id"}
        static var sequenceNumber: FieldKey { "sequence_number" }
        static var consensusTimestamp: FieldKey { "consensus_timestamp" }
        static var payerAccountId: FieldKey { "payer_account_id" }
        static var runningHash: FieldKey { "running_hash" }
        static var rawBase64: FieldKey { "raw_base64" }
        static var decodedJSON: FieldKey { "decoded_json" }
        static var isValidJSON: FieldKey { "is_valid_json" }
    }
}
