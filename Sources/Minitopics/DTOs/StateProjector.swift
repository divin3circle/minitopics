import Fluent
import Vapor

struct StateProjector: Sendable {

    func decodePayload(base64: String) -> (json: [String: AnyCodableValue]?, isValid: Bool) {
        guard let data = Data(base64Encoded: base64),
              let decoded = try? JSONDecoder().decode([String: AnyCodableValue].self, from: data) else {
            return (nil, false)
        }
        return (decoded, true)
    }

    func applyProjection(
        topic: IndexedTopic,
        topicUUID: UUID,
        message: MirrorNodeMessageDTO,
        payload: [String: AnyCodableValue]?,
        on db: any Database
    ) async throws {
        guard let payload else { return }

        switch topic.projectionMode {
        case .appendOnly:
            return

        case .entityState:
            try await projectEntityState(
                topic: topic,
                topicUUID: topicUUID,
                message: message,
                payload: payload,
                on: db
            )

        case .hcs20Points:
            try await projectHCS20Points(
                topic: topic,
                topicUUID: topicUUID,
                message: message,
                payload: payload,
                on: db
            )
        }
    }


    private func projectEntityState(
        topic: IndexedTopic,
        topicUUID: UUID,
        message: MirrorNodeMessageDTO,
        payload: [String: AnyCodableValue],
        on db: any Database
    ) async throws {
        guard let pkField = topic.primaryKeyField,
              let entityKey = payload[pkField]?.stringValue,
              !entityKey.isEmpty else {
            return
        }

        if let existing = try await ProjectedState.query(on: db)
            .filter(\.$topic.$id == topicUUID)
            .filter(\.$entityKey == entityKey)
            .first() {
            var merged = existing.stateJSON
            for (key, value) in payload {
                merged[key] = value
            }
            existing.stateJSON = merged
            existing.lastUpdatedSequence = message.sequenceNumber
            existing.lastConsensusTimestamp = message.consensusTimestamp
            try await existing.save(on: db)
        } else {
            let newState = ProjectedState(
                topicUUID: topicUUID,
                topicId: topic.topicId,
                entityKey: entityKey,
                lastUpdatedSequence: message.sequenceNumber,
                lastConsensusTimestamp: message.consensusTimestamp,
                stateJson: payload
            )
            try await newState.save(on: db)
        }
    }


    private func projectHCS20Points(
        topic: IndexedTopic,
        topicUUID: UUID,
        message: MirrorNodeMessageDTO,
        payload: [String: AnyCodableValue],
        on db: any Database
    ) async throws {
        guard case .string(let protocolName) = payload["p"], protocolName.lowercased() == "hcs-20",
              case .string(let op) = payload["op"],
              case .string(let tick) = payload["tick"],
              case .string(let amtStr) = payload["amt"],
              let amount = Int(amtStr) else {
            return
        }

        switch op.lowercased() {
        case "mint":
            if case .string(let toAccount) = payload["to"] {
                try await adjustBalance(
                    topic: topic, topicUUID: topicUUID, tick: tick,
                    accountId: toAccount, delta: amount, message: message, on: db
                )
            }
        case "burn":
            if case .string(let fromAccount) = payload["from"] {
                try await adjustBalance(
                    topic: topic, topicUUID: topicUUID, tick: tick,
                    accountId: fromAccount, delta: -amount, message: message, on: db
                )
            }
        case "transfer":
            if case .string(let fromAccount) = payload["from"],
               case .string(let toAccount) = payload["to"] {
                try await adjustBalance(
                    topic: topic, topicUUID: topicUUID, tick: tick,
                    accountId: fromAccount, delta: -amount, message: message, on: db
                )
                try await adjustBalance(
                    topic: topic, topicUUID: topicUUID, tick: tick,
                    accountId: toAccount, delta: amount, message: message, on: db
                )
            }
        default:
            break
        }
    }

    private func adjustBalance(
        topic: IndexedTopic,
        topicUUID: UUID,
        tick: String,
        accountId: String,
        delta: Int,
        message: MirrorNodeMessageDTO,
        on db: any Database
    ) async throws {
        let entityKey = "\(tick.lowercased()):\(accountId)"
        let existing = try await ProjectedState.query(on: db)
            .filter(\.$topic.$id == topicUUID)
            .filter(\.$entityKey == entityKey)
            .first()

        let currentBalance: Int
        if case .int(let bal) = existing?.stateJSON["balance"] {
            currentBalance = bal
        } else {
            currentBalance = 0
        }

        let updatedBalance = max(0, currentBalance + delta)
        let newStateDict: [String: AnyCodableValue] = [
            "tick": .string(tick),
            "accountId": .string(accountId),
            "balance": .int(updatedBalance)
        ]

        if let existing {
            existing.stateJSON = newStateDict
            existing.lastUpdatedSequence = message.sequenceNumber
            existing.lastConsensusTimestamp = message.consensusTimestamp
            try await existing.save(on: db)
        } else {
            let record = ProjectedState(
                topicUUID: topicUUID,
                topicId: topic.topicId,
                entityKey: entityKey,
                lastUpdatedSequence: message.sequenceNumber,
                lastConsensusTimestamp: message.consensusTimestamp,
                stateJson: newStateDict
            )
            try await record.save(on: db)
        }
    }
}
