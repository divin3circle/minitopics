import Fluent
import FluentPostgresDriver
import Foundation
public import Vapor

struct PollerManagerKey: StorageKey {
    typealias Value = TopicPollerManager
}

extension Application {
    var pollerManager: TopicPollerManager {
        get {
            guard let manager = storage[PollerManagerKey.self] else {
                fatalError("TopicPollerManager not configured")
            }
            return manager
        }
        set {
            storage[PollerManagerKey.self] = newValue
        }
    }
}

struct PollerLifecycleHandler: LifecycleHandler {
    func didBoot(_ application: Application) throws {
        Task {
            await application.pollerManager.startAllActiveTopics()
        }
    }

    func shutdown(_ application: Application) {
        let manager = application.pollerManager
        let semaphore = DispatchSemaphore(value: 0)
        Task {
            await manager.stopAll()
            semaphore.signal()
        }
        semaphore.wait()
    }
}

public func configure(_ app: Application) async throws {
    let hostname = Environment.get("DATABASE_HOST") ?? "localhost"
    let port = Environment.get("DATABASE_PORT").flatMap(Int.init(_:)) ?? SQLPostgresConfiguration.ianaPortNumber
    let username = Environment.get("DATABASE_USERNAME") ?? "vapor_username"
    let password = Environment.get("DATABASE_PASSWORD") ?? "vapor_password"
    let database = Environment.get("DATABASE_NAME") ?? "vapor_database"

    let postgresConfig = SQLPostgresConfiguration(
        hostname: hostname,
        port: port,
        username: username,
        password: password,
        database: database,
        tls: .disable
    )
    app.databases.use(.postgres(configuration: postgresConfig), as: .psql)

    app.migrations.add(CreateIndexedTopic())
    app.migrations.add(CreateIndexedMessage())
    app.migrations.add(CreateProjectedState())

    try await app.autoMigrate()

    app.pollerManager = TopicPollerManager(app: app)
    app.lifecycle.use(PollerLifecycleHandler())

    try routes(app)
}
