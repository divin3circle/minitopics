import Foundation
import Vapor

struct PaginationMeta: Content, Sendable {
    let total: Int
    let limit: Int
    let offset: Int
}

struct PaginatedMessagesResponse: Content, Sendable {
    let topicId: String
    let pagination: PaginationMeta
    let data: [MessageItemDTO]
}

struct MessageItemDTO: Content, Sendable {
    let sequenceNumber: Int64
    let consensusTimestamp: String
    let payerAccountId: String
    let payload: [String: AnyCodableValue]?
    let rawBase64: String
    let isValidJson: Bool

    init(from model: IndexedMessage) {
        self.sequenceNumber = model.sequenceNumber
        self.consensusTimestamp = model.consensusTimestamp
        self.payerAccountId = model.payerAccountId
        self.payload = model.decodedJSON
        self.rawBase64 = model.rawBase64
        self.isValidJson = model.isValidJSON
    }
}

struct ProjectedStateResponse: Content, Sendable {
    let topicId: String
    let asOfSequence: Int64
    let pagination: PaginationMeta
    let data: [StateItemDTO]
}

struct StateItemDTO: Content, Sendable {
    let entityKey: String
    let lastUpdatedSequence: Int64
    let lastConsensusTimestamp: String
    let state: [String: AnyCodableValue]

    init(from model: ProjectedState) {
        self.entityKey = model.entityKey
        self.lastUpdatedSequence = model.lastUpdatedSequence
        self.lastConsensusTimestamp = model.lastConsensusTimestamp
        self.state = model.stateJSON
    }
}

struct SequenceProofResponse: Content, Sendable {
    let topicId: String
    let sequenceNumber: Int64
    let consensusTimestamp: String
    let storedRunningHash: String
    let verified: Bool
}
