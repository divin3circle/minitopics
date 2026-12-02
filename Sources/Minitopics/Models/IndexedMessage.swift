import Fluent
import Vapor

final class IndexedMessage: Model, @unchecked Sendable {
    static let schema: String = Schemas.messages.rawValue

    @ID
    var id: UUID?

    @Parent(key: FieldKeys.topic)
    var topic: IndexedTopic

    @Field(key: FieldKeys.topicID)
    var topicId: String

    @Field(key: FieldKeys.sequenceNumber)
    var sequenceNumber: Int64

    @Field(key: FieldKeys.consensusTimestamp)
    var consensusTimestamp: String

    @Field(key: FieldKeys.payerAccountId)
    var payerAccountId: String

    @Field(key: FieldKeys.runningHash)
    var runningHash: String

    @Field(key: FieldKeys.rawBase64)
    var rawBase64: String

    @OptionalField(key: FieldKeys.decodedJSON)
    var decodedJSON: [String: AnyCodableValue]?

    @Field(key: FieldKeys.isValidJSON)
    var isValidJSON: Bool

    init() {}

    init(
        id: UUID? = nil,
        topicUUID: UUID,
        topicId: String,
        sequenceNumber: Int64,
        consensusTimestamp: String,
        payerAccountId: String,
        runningHash: String,
        rawBase64: String,
        decodedJson: [String: AnyCodableValue]?,
        isValidJson: Bool
    ) {
        self.id = id
        self.$topic.id = topicUUID
        self.topicId = topicId
        self.sequenceNumber = sequenceNumber
        self.consensusTimestamp = consensusTimestamp
        self.payerAccountId = payerAccountId
        self.runningHash = runningHash
        self.rawBase64 = rawBase64
        self.decodedJSON = decodedJson
        self.isValidJSON = isValidJson
    }
}

extension IndexedMessage: Content {}
