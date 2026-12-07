import Fluent
import FluentKit
import Foundation
import Vapor

struct TopicController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let topics = routes.grouped("topics")

        // Public/Dashboard read endpoint
        topics.get(use: listTopics)

        // Protected Admin endpoints
        let admin = topics.grouped(AdminAuthMiddleware())
        admin.post(use: registerTopic)
        admin.post(":topicId", "replay", use: replayTopic)
        admin.delete(":topicId", use: deleteTopic)
    }

    // POST /api/v1/topics
    @Sendable
    func registerTopic(req: Request) async throws -> Response {
        try RegisterTopicRequest.validate(content: req)
        let input = try req.content.decode(RegisterTopicRequest.self)

        if input.projectionMode == .entityState && (input.primaryKeyField?.isEmpty ?? true) {
            throw Abort(.badRequest, reason: "primaryKeyField is required when projectionMode is ENTITY_STATE.")
        }

        // Prevent duplicate registration on the same network
        let existing = try await IndexedTopic.query(on: req.db)
            .filter(\.$topicId == input.topicId)
            .filter(\.$network == input.network)
            .first()

        if existing != nil {
            throw Abort(.conflict, reason: "Topic \(input.topicId) is already registered on \(input.network).")
        }

        let startSeq = max(0, (input.startSequence ?? 1) - 1)
        let topic = IndexedTopic(
            topicId: input.topicId,
            network: input.network,
            name: input.name,
            projectionMode: input.projectionMode,
            primaryKeyField: input.primaryKeyField,
            status: .syncing,
            lastIndexedSequence: startSeq
        )

        try await topic.save(on: req.db)

        if let uuid = topic.id {
            await req.application.pollerManager.startWorker(for: uuid)
        }

        let payload = TopicStatusResponse(
            id: topic.id!,
            topicId: topic.topicId,
            name: topic.name,
            network: topic.network,
            projectionMode: topic.projectionMode,
            primaryKeyField: topic.primaryKeyField,
            status: topic.status,
            lastIndexedSequence: topic.lastIndexedSequence,
            latestNetworkSequence: nil,
            lag: nil,
            errorMessage: topic.errorMessage,
            lastSyncedAt: topic.lastSyncedAt,
            createdAt: topic.createdAt
        )

        return try await payload.encodeResponse(status: .created, for: req)
    }

    // GET /api/v1/topics
    @Sendable
    func listTopics(req: Request) async throws -> [TopicStatusResponse] {
        let topics = try await IndexedTopic.query(on: req.db)
            .sort(\.$createdAt, .descending)
            .all()

        let mirrorClient = MirrorNodeClient(client: req.client)
        var results: [TopicStatusResponse] = []

        for topic in topics {
            let latestSeq = try? await mirrorClient.fetchLatestSequence(
                topicId: topic.topicId,
                network: Networks.GetNetworkFromString(from: topic.network)
            )
            let lag: Int64? = latestSeq.map { max(0, $0 - topic.lastIndexedSequence) }

            results.append(TopicStatusResponse(
                id: topic.id!,
                topicId: topic.topicId,
                name: topic.name,
                network: topic.network,
                projectionMode: topic.projectionMode,
                primaryKeyField: topic.primaryKeyField,
                status: topic.status,
                lastIndexedSequence: topic.lastIndexedSequence,
                latestNetworkSequence: latestSeq,
                lag: lag,
                errorMessage: topic.errorMessage,
                lastSyncedAt: topic.lastSyncedAt,
                createdAt: topic.createdAt
            ))
        }

        return results
    }

    // POST /api/v1/topics/:topicId/replay
    @Sendable
    func replayTopic(req: Request) async throws -> HTTPStatus {
        guard let topicId = req.parameters.get("topicId"),
              let topic = try await IndexedTopic.query(on: req.db)
                .filter(\.$topicId == topicId)
                .first(),
              let uuid = topic.id else {
            throw Abort(.notFound, reason: "Topic not found.")
        }

        let input = try req.content.decode(ReplayTopicRequest.self)
        let resetCursor = max(0, input.fromSequence - 1)

        // Stop active worker before wiping data
        await req.application.pollerManager.stopWorker(for: uuid)

        try await req.db.transaction { tx in
            // Delete messages from `fromSequence` onward
            try await IndexedMessage.query(on: tx)
                .filter(\.$topic.$id == uuid)
                .filter(\.$sequenceNumber >= input.fromSequence)
                .delete()

            // Wipe projected state for clean deterministic rebuild
            try await ProjectedState.query(on: tx)
                .filter(\.$topic.$id == uuid)
                .delete()

            topic.lastIndexedSequence = resetCursor
            topic.status = .syncing
            topic.errorMessage = nil
            try await topic.save(on: tx)
        }

        // Restart worker
        await req.application.pollerManager.startWorker(for: uuid)

        return .accepted
    }

    // DELETE /api/v1/topics/:topicId
    @Sendable
    func deleteTopic(req: Request) async throws -> HTTPStatus {
        guard let topicId = req.parameters.get("topicId"),
              let topic = try await IndexedTopic.query(on: req.db)
                .filter(\.$topicId == topicId)
                .first(),
              let uuid = topic.id else {
            throw Abort(.notFound, reason: "Topic not found.")
        }

        await req.application.pollerManager.stopWorker(for: uuid)
        try await topic.delete(on: req.db) // Cascade deletes messages & projected state

        return .noContent
    }
}
