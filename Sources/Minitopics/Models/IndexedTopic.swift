import Vapor
import Fluent

enum ProjectionMode: String, Codable, Sendable {
    case appendOnly = "APPEND_ONLY"
    case entityState = "ENTITY_STATE"
    case hcs20Points = "HCS_20_POINTS"
}

enum SyncStatus: String, Codable, Sendable {
    case syncing = "SYNCING"
    case healthy = "HEALTHY"
    case paused = "PAUSED"
    case error = "ERROR"
}

final class IndexedTopic: Model, @unchecked Sendable {
    static let schema: String = Schemas.topics.rawValue

    @ID
    var id: UUID?

    @Field(key: FieldKeys.topicId)
    var topicId: String

    @Field(key: FieldKeys.name)
    var name: String

    @Field(key: FieldKeys.network)
    var network: String

    @Enum(key: FieldKeys.projectionMode)
    var projectionMode: ProjectionMode

    @OptionalField(key: FieldKeys.primaryKeyField)
    var primaryKeyField: String?

    @Enum(key: FieldKeys.status)
    var status: SyncStatus

    @Field(key: FieldKeys.lastIndexedSequence)
    var lastIndexedSequence: Int64

    @OptionalField(key: FieldKeys.errorMessage)
    var errorMessage: String?

    @OptionalField(key: FieldKeys.lastSyncedAt)
    var lastSequenceAt: Date?

    @Timestamp(key: FieldKeys.createdAt, on: .create)
    var createdAt: Date?

    @Children(for: \.$topic)
    var messages: [IndexedMessage]

    @Children(for: \.$topic)
    var projectedStates: [ProjectedState]

    init() {}

    init(
        id: UUID? = nil,
        topicId: String,
        network: String,
        name: String,
        projectionMode: ProjectionMode,
        primaryKeyField: String? = nil,
        status: SyncStatus = .syncing,
        lastIndexedSequence: Int64 = 0
    ) {
        self.id = id
        self.topicId = topicId
        self.network = network
        self.name = name
        self.projectionMode = projectionMode
        self.primaryKeyField = primaryKeyField
        self.status = status
        self.lastIndexedSequence = lastIndexedSequence
    }

}

extension IndexedTopic: Content {}
