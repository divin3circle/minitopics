import Fluent
import Vapor

actor TopicPollerManager {
    private var activeTasks: [UUID: Task<Void, Never>] = [:]
    private let app: Application
    private let mirrorClient: MirrorNodeClient
    private let projector = StateProjector()

    init(app: Application) {
        self.app = app
        self.mirrorClient = MirrorNodeClient(client: app.client)
    }

    func startAllActiveTopics() async {
        do {
            let topics = try await IndexedTopic.query(on: app.db)
                .filter(\.$status != .paused)
                .all()

            for topic in topics {
                if let id = topic.id {
                    startWorker(for: id)
                }
            }
            app.logger.info("HieroStream started \(topics.count) topic worker(s).")
        } catch {
            app.logger.error("Failed to load active topics on boot: \(error)")
        }
    }

    func startWorker(for topicUUID: UUID) {
        activeTasks[topicUUID]?.cancel()

        let task = Task { [weak self] in
            guard let self else { return }
            await self.runPollLoop(topicUUID: topicUUID)
        }
        activeTasks[topicUUID] = task
    }

    func stopWorker(for topicUUID: UUID) {
        activeTasks[topicUUID]?.cancel()
        activeTasks.removeValue(forKey: topicUUID)
    }

    func stopAll() {
        for (_, task) in activeTasks {
            task.cancel()
        }
        activeTasks.removeAll()
    }


    private func runPollLoop(topicUUID: UUID) async {
        while !Task.isCancelled {
            do {
                guard let topic = try await IndexedTopic.find(topicUUID, on: app.db) else {
                    break
                }

                if topic.status == .paused {
                    break
                }

                var network: Networks

                switch topic.network {
                    case "mainnet":
                    network = .mainnet
                    case "previenet":
                    network = .previewnet
                    default:
                    network = .testnet
                }

                let response = try await mirrorClient.fetchMessages(
                    topicId: topic.topicId,
                    network: network,
                    afterSequence: topic.lastIndexedSequence
                )

                if response.messages.isEmpty {
                    if topic.status != .healthy {
                        topic.status = .healthy
                        topic.errorMessage = nil
                        topic.lastSyncedAt = Date()
                        try await topic.save(on: app.db)
                    }
                    try await Task.sleep(for: .milliseconds(1500))
                    continue
                }

                try await processBatch(topic: topic, topicUUID: topicUUID, messages: response.messages)

                if response.messages.count < 100 {
                    try await Task.sleep(for: .milliseconds(1000))
                }

            } catch is CancellationError {
                break
            } catch {
                app.logger.error("Worker error for topic \(topicUUID): \(error)")
                if let topic = try? await IndexedTopic.find(topicUUID, on: app.db) {
                    topic.status = .error
                    topic.errorMessage = error.localizedDescription
                    try? await topic.save(on: app.db)
                }
                try? await Task.sleep(for: .seconds(5))
            }
        }
    }

    private func processBatch(
        topic: IndexedTopic,
        topicUUID: UUID,
        messages: [MirrorNodeMessageDTO]
    ) async throws {
        let startingSequence = topic.lastIndexedSequence + 1
        let projector = self.projector

        try await app.db.transaction { tx in
            var expectedSequence = startingSequence

            for msg in messages {
                // Strict gap check: halt if Mirror Node skipped a sequence number
                guard msg.sequenceNumber == expectedSequence else {
                    throw Abort(.conflict, reason: "Sequence gap detected: expected \(expectedSequence), got \(msg.sequenceNumber)")
                }

                let decoded = projector.decodePayload(base64: msg.message)

                let record = IndexedMessage(
                    topicUUID: topicUUID,
                    topicId: topic.topicId,
                    sequenceNumber: msg.sequenceNumber,
                    consensusTimestamp: msg.consensusTimestamp,
                    payerAccountId: msg.payerAccountId,
                    runningHash: msg.runningHash,
                    rawBase64: msg.message,
                    decodedJson: decoded.json,
                    isValidJson: decoded.isValid
                )
                try await record.save(on: tx)

                try await projector.applyProjection(
                    topic: topic,
                    topicUUID: topicUUID,
                    message: msg,
                    payload: decoded.json,
                    on: tx
                )

                expectedSequence += 1
            }

            topic.lastIndexedSequence = expectedSequence - 1
            topic.status = .healthy
            topic.errorMessage = nil
            topic.lastSyncedAt = Date()
            try await topic.save(on: tx)
        }
    }

}
