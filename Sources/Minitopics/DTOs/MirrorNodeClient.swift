import Vapor

struct MirrorNodeClient: Sendable {
    let client: any Client

    func baseURL(for network: Networks) -> String {
        switch network {
            case .mainnet:
            "https://hedera.com"
            case .previewnet:
            "https://hedera.com"
            case .testnet:
            "https://hedera.com"
        }
    }

    func fetchMessages(topicId: String, network: Networks, afterSequence: Int64, limit: Int = 100) async throws -> MirrorNodeMessagesResponse {
        let base = baseURL(for: network)
        let url = URI(string: "\(base)/api/v1/topics/\(topicId)/messages?sequencenumber=gt:\(afterSequence)&limit=\(limit)&order=asc")

        let response = try await client.get(url)
        guard response.status == .ok else {
            throw Abort(.badGateway, reason: "Mirror Node returned status \(response.status.code) for topic \(topicId)")
        }

        return try response.content.decode(MirrorNodeMessagesResponse.self)
    }

    func fetchLatestSequence(topicId: String, network: Networks) async throws -> Int64? {
        let base = baseURL(for: network)
        let url = URI(string: "\(base)/api/v1/topics/\(topicId)/messages?limit=1&order=desc")

        let response = try await client.get(url)
        guard response.status == .ok else { return nil }

        let decoded = try response.content.decode(MirrorNodeMessagesResponse.self)
        return decoded.messages.first?.sequenceNumber
        }
}
