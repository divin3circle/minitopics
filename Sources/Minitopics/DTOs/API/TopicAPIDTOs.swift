import Foundation
import Vapor

struct RegisterTopicRequest: Content, Validatable, Sendable {
    let topicId: String
    let network: String
    let name: String
    let projectionMode: ProjectionMode
    let startSequence: Int64?
    let primaryKeyField: String?

    static func validations(_ validations: inout Validations) {
        validations.add("topicId", as: String.self, is: .pattern("^0\\.0\\.[1-9][0-9]*$"))
        validations.add("network", as: String.self, is: .in("mainnet", "testnet", "previewnet"))
        validations.add("name", as: String.self, is: !.empty)
    }
}

struct ReplayTopicRequest: Content, Sendable {
    let fromSequence: Int64
}

struct TopicStatusResponse: Content, Sendable {
    let id: UUID
    let topicId: String
    let name: String
    let network: String
    let projectionMode: ProjectionMode
    let primaryKeyField: String?
    let status: SyncStatus
    let lastIndexedSequence: Int64
    let latestNetworkSequence: Int64?
    let lag: Int64?
    let errorMessage: String?
    let lastSyncedAt: Date?
    let createdAt: Date?
}
