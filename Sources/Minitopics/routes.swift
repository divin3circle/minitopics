import Fluent
import Vapor

func routes(_ app: Application) throws {
    app.get("health") { _ in
        return ["status": "ok", "service": "HieroStream"]
    }

    let apiV1 = app.grouped("api", "v1")
    try apiV1.register(collection: TopicController())
    try apiV1.register(collection: QueryController())
}
