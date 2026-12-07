import Fluent
import FluentKit
import Foundation
import Vapor

struct QueryController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let topicRoutes = routes.grouped("topics", ":topicId")

        topicRoutes.get("messages", use: getMessages)
        topicRoutes.get("state", use: getProjectedState)
        topicRoutes.get("state", ":entityKey", use: getSingleEntityState)
        topicRoutes.get("proof", ":sequenceNumber", use: getSequenceProof)
    }

    // GET /api/v1/topics/:topicId/messages
    @Sendable
    func getMessages(req: Request) async throws -> PaginatedMessagesResponse {
        let topic = try await findTopic(req: req)
        let uuid = try topic.requireID()

        let limit = min(100, max(1, (try? req.query.get(Int.self, at: "limit")) ?? 25))
        let offset = max(0, (try? req.query.get(Int.self, at: "offset")) ?? 0)
        let sortParam = (try? req.query.get(String.self, at: "sort")) ?? "desc"
        let payerId = try? req.query.get(String.self, at: "payerId")
        let sequenceGt = try? req.query.get(Int64.self, at: "sequenceGt")

        var query = IndexedMessage.query(on: req.db)
            .filter(\.$topic.$id == uuid)

        if let payerId, !payerId.isEmpty {
            query = query.filter(\.$payerAccountId == payerId)
        }
        if let sequenceGt {
            query = query.filter(\.$sequenceNumber > sequenceGt)
        }

        let total = try await query.count()
        let direction: DatabaseQuery.Sort.Direction = (sortParam.lowercased() == "asc") ? .ascending : .descending

        let records = try await query
            .sort(\.$sequenceNumber, direction)
            .limit(limit)
            .offset(offset)
            .all()

        return PaginatedMessagesResponse(
            topicId: topic.topicId,
            pagination: PaginationMeta(total: total, limit: limit, offset: offset),
            data: records.map(MessageItemDTO.init(from:))
        )
    }

    // GET /api/v1/topics/:topicId/state
    @Sendable
    func getProjectedState(req: Request) async throws -> ProjectedStateResponse {
        let topic = try await findTopic(req: req)
        let uuid = try topic.requireID()

        let limit = min(100, max(1, (try? req.query.get(Int.self, at: "limit")) ?? 25))
        let offset = max(0, (try? req.query.get(Int.self, at: "offset")) ?? 0)

        let query = ProjectedState.query(on: req.db)
            .filter(\.$topic.$id == uuid)
            .sort(\.$lastUpdatedSequence, .descending)

        let total = try await query.count()
        let records = try await query
            .limit(limit)
            .offset(offset)
            .all()

        return ProjectedStateResponse(
            topicId: topic.topicId,
            asOfSequence: topic.lastIndexedSequence,
            pagination: PaginationMeta(total: total, limit: limit, offset: offset),
            data: records.map(StateItemDTO.init(from:))
        )
    }

    // GET /api/v1/topics/:topicId/state/:entityKey
    @Sendable
    func getSingleEntityState(req: Request) async throws -> StateItemDTO {
        let topic = try await findTopic(req: req)
        let uuid = try topic.requireID()

        guard let entityKey = req.parameters.get("entityKey") else {
            throw Abort(.badRequest, reason: "Missing entityKey parameter.")
        }

        guard let record = try await ProjectedState.query(on: req.db)
            .filter(\.$topic.$id == uuid)
            .filter(\.$entityKey == entityKey)
            .first() else {
            throw Abort(.notFound, reason: "No projected state found for key '\(entityKey)'.")
        }

        return StateItemDTO(from: record)
    }

    // GET /api/v1/topics/:topicId/proof/:sequenceNumber
    @Sendable
    func getSequenceProof(req: Request) async throws -> SequenceProofResponse {
        let topic = try await findTopic(req: req)
        let uuid = try topic.requireID()

        guard let seq = req.parameters.get("sequenceNumber", as: Int64.self) else {
            throw Abort(.badRequest, reason: "Invalid sequenceNumber parameter.")
        }

        guard let record = try await IndexedMessage.query(on: req.db)
            .filter(\.$topic.$id == uuid)
            .filter(\.$sequenceNumber == seq)
            .first() else {
            throw Abort(.notFound, reason: "Sequence #\(seq) not found in local index.")
        }

        return SequenceProofResponse(
            topicId: topic.topicId,
            sequenceNumber: record.sequenceNumber,
            consensusTimestamp: record.consensusTimestamp,
            storedRunningHash: record.runningHash,
            verified: !record.runningHash.isEmpty
        )
    }

    private func findTopic(req: Request) async throws -> IndexedTopic {
        guard let topicId = req.parameters.get("topicId"),
              let topic = try await IndexedTopic.query(on: req.db)
                .filter(\.$topicId == topicId)
                .first() else {
            throw Abort(.notFound, reason: "Indexed topic not found.")
        }
        return topic
    }
}
