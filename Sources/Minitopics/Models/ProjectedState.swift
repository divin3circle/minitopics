import Fluent
import Vapor

final class ProjectedState: Model, @unchecked Sendable {
    static let schema: String = Schemas.state.rawValue

    @ID
    var id: UUID?

    @Parent(key: FieldKeys.topic)
    var topic: IndexedTopic

    @Field(key: FieldKeys.topicId)
    var topicId: String

    @Field(key: FieldKeys.entityKey)
    var entityKey: String

    @Field(key: FieldKeys.lastUpdatedSequence)
    var lastUpdatedSequence: Int64

    @Field(key: FieldKeys.lastConsensusTimestamp)
    var lastConsensusTimestamp: String

    @Field(key: FieldKeys.stateJSON)
    var stateJSON: [String: AnyCodableValue]

    init() {}

    init(
        id: UUID? = nil,
        topicUUID: UUID,
        topicId: String,
        entityKey: String,
        lastUpdatedSequence: Int64,
        lastConsensusTimestamp: String,
        stateJson: [String: AnyCodableValue]
    ) {
        self.id = id
        self.$topic.id = topicUUID
        self.topicId = topicId
        self.entityKey = entityKey
        self.lastUpdatedSequence = lastUpdatedSequence
        self.lastConsensusTimestamp = lastConsensusTimestamp
        self.stateJSON = stateJson
    }

}
