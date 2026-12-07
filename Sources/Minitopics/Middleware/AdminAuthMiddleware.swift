import Foundation
import Vapor

struct AdminAuthMiddleware: AsyncMiddleware {
    func respond(to request: Request, chainingTo next: any AsyncResponder) async throws -> Response {
        let expectedKey = Environment.get("ADMIN_API_KEY") ?? "dev-admin-key"

        guard let bearer = request.headers.bearerAuthorization,
              bearer.token == expectedKey else {
            throw Abort(.unauthorized, reason: "Invalid or missing Admin Bearer token.")
        }

        return try await next.respond(to: request)
    }
}
