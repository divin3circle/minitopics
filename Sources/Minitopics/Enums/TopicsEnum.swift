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
