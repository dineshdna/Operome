import ActivityKit
import Foundation
import Observation

@Observable
@MainActor
final class OTTimerService {
    static let shared = OTTimerService()

    enum Milestone: String, CaseIterable, Identifiable {
        case incision = "Incision"
        case craniotomy = "Craniotomy / Exposure"
        case durotomy = "Durotomy"
        case resection = "Resection / Clipping"
        case hemostasis = "Hemostasis"
        case closure = "Closure"

        var id: String { rawValue }
    }

    var isRunning = false
    var isPaused = false
    var procedureName = ""
    var currentMilestone: Milestone = .incision
    var elapsedSeconds: TimeInterval = 0

    private var segmentStart: Date?
    private var accumulatedSeconds: TimeInterval = 0
    private var tickerTask: Task<Void, Never>?
    private var currentActivity: Activity<OperomeOTActivityAttributes>?

    private init() {}

    func start(procedureName: String, specialty: String) {
        self.procedureName = procedureName.isEmpty ? "Surgical Case" : procedureName
        self.accumulatedSeconds = 0
        self.elapsedSeconds = 0
        self.currentMilestone = .incision
        self.segmentStart = .now
        self.isRunning = true
        self.isPaused = false
        startTicker()
        startLiveActivity(specialty: specialty)
        OperomeLogger.shared.info(.timer, "Started OT timer for \(self.procedureName)")
    }

    func pause() {
        guard isRunning, !isPaused, let start = segmentStart else { return }
        accumulatedSeconds += Date().timeIntervalSince(start)
        elapsedSeconds = accumulatedSeconds
        segmentStart = nil
        isPaused = true
        updateLiveActivity()
    }

    func resume() {
        guard isRunning, isPaused else { return }
        segmentStart = .now
        isPaused = false
        updateLiveActivity()
    }

    func stampMilestone(_ milestone: Milestone) {
        currentMilestone = milestone
        updateLiveActivity()
    }

    func stopAndReturnMinutes() -> Int {
        if let start = segmentStart, !isPaused {
            accumulatedSeconds += Date().timeIntervalSince(start)
        }
        let totalMinutes = max(5, Int((accumulatedSeconds / 60.0).rounded()))
        tickerTask?.cancel()
        tickerTask = nil
        isRunning = false
        isPaused = false
        segmentStart = nil
        accumulatedSeconds = 0
        elapsedSeconds = 0
        endLiveActivity()
        OperomeLogger.shared.info(.timer, "Stopped OT timer (\(totalMinutes)m)")
        return totalMinutes
    }

    var formattedElapsed: String {
        let total = Int(elapsedSeconds)
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%02d:%02d", m, s)
    }

    private func startTicker() {
        tickerTask?.cancel()
        tickerTask = Task {
            while !Task.isCancelled && isRunning {
                if !isPaused, let start = segmentStart {
                    elapsedSeconds = accumulatedSeconds + Date().timeIntervalSince(start)
                }
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    private func startLiveActivity(specialty: String) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let attributes = OperomeOTActivityAttributes(procedureName: procedureName, specialty: specialty)
        let state = OperomeOTActivityAttributes.ContentState(
            startedAt: .now,
            elapsedBeforePause: 0,
            isPaused: false,
            currentMilestone: currentMilestone.rawValue
        )
        currentActivity = try? Activity.request(
            attributes: attributes,
            content: .init(state: state, staleDate: nil),
            pushType: nil
        )
    }

    private func updateLiveActivity() {
        guard let activity = currentActivity else { return }
        let state = OperomeOTActivityAttributes.ContentState(
            startedAt: segmentStart ?? .now,
            elapsedBeforePause: accumulatedSeconds,
            isPaused: isPaused,
            currentMilestone: currentMilestone.rawValue
        )
        Task {
            await activity.update(ActivityContent(state: state, staleDate: nil))
        }
    }

    private func endLiveActivity() {
        guard let activity = currentActivity else { return }
        let finalState = OperomeOTActivityAttributes.ContentState(
            startedAt: .now,
            elapsedBeforePause: accumulatedSeconds,
            isPaused: true,
            currentMilestone: "Completed"
        )
        Task {
            await activity.end(ActivityContent(state: finalState, staleDate: nil), dismissalPolicy: .immediate)
        }
        currentActivity = nil
    }
}
