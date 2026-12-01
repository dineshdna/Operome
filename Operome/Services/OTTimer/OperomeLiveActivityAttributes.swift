import ActivityKit
import Foundation

struct OperomeOTActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var startedAt: Date
        var elapsedBeforePause: TimeInterval
        var isPaused: Bool
        var currentMilestone: String
    }

    var procedureName: String
    var specialty: String
}
