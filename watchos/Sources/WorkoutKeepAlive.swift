import HealthKit

/// Keeps the app running with the wrist down by holding a workout session. The session is
/// only a keep-alive: it has no workout builder, so nothing is saved to Health.
/// The Wear OS counterpart is StreamingService.kt.
@MainActor
final class WorkoutKeepAlive: NSObject {
    /// True once Health access was refused; readings then stop when the wrist goes down.
    private(set) var denied = false

    private let store = HKHealthStore()
    private var session: HKWorkoutSession?
    private var wanted = false

    func hold() {
        guard !wanted, HKHealthStore.isHealthDataAvailable() else { return }
        wanted = true
        // Running a session takes permission to save workouts, even though we never save one.
        store.requestAuthorization(toShare: [HKObjectType.workoutType()], read: []) { [weak self] _, _ in
            Task { @MainActor in self?.startSession() }
        }
    }

    func release() {
        wanted = false
        session?.end()
        session = nil
    }

    private func startSession() {
        denied = store.authorizationStatus(for: HKObjectType.workoutType()) == .sharingDenied
        // `wanted` is false if we were released while the permission prompt was up.
        guard wanted, !denied, session == nil else { return }
        let config = HKWorkoutConfiguration()
        config.activityType = .climbing
        config.locationType = .indoor
        guard let s = try? HKWorkoutSession(healthStore: store, configuration: config) else { return }
        s.delegate = self
        s.startActivity(with: Date())
        session = s
    }

    /// The system ended the session, usually because a workout started in another app.
    /// `wanted` stays true, so we don't take it back until the next connection.
    private func sessionEnded(_ ended: HKWorkoutSession) {
        if ended === session { session = nil }
    }
}

extension WorkoutKeepAlive: HKWorkoutSessionDelegate {
    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didChangeTo toState: HKWorkoutSessionState,
                                    from fromState: HKWorkoutSessionState, date: Date) {
        guard toState == .ended else { return }
        Task { @MainActor in self.sessionEnded(workoutSession) }
    }

    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {
        Task { @MainActor in self.sessionEnded(workoutSession) }
    }
}
