import Vapor

struct MirrorNodeMessagesResponse: Content, Sendable {
    let messages: [MirrorNodeMessageDTO]
    let links: MirrorNodeLinksDTO?
}

struct MirrorNodeMessageDTO: Content, Sendable {
    let consensusTimestamp: String
    let message: String
    let payerAccountId: String
    let runningHash: String
    let runningHashVersion: Int
    let sequenceNumber: Int64
    let topicId: String

    enum CodingKeys: String, CodingKey {
        case consensusTimestamp = "consensus_timestamp"
        case message
        case payerAccountId = "payer_account_id"
        case runningHash = "running_hash"
        case runningHashVersion = "running_hash_version"
        case sequenceNumber = "sequence_number"
        case topicId = "topic_id"
    }
}

struct MirrorNodeLinksDTO: Content, Sendable {
    let next: String?
}
