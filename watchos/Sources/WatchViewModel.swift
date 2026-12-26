import Foundation
import GripCore

enum DeviceKind: String, CaseIterable, Identifiable {
    case forceBoard = "Force Board"
    case progressor = "Progressor"
    case whc06 = "WH-C06"
    var id: String { rawValue }
}

/// Swift twin of LiveViewModel.kt: platform ForceSource -> shared ForceSession -> UI.
@MainActor
final class WatchViewModel: ObservableObject {
    @Published private(set) var device: DeviceKind?
    @Published private(set) var measurement: ForceMeasurement?
    @Published private(set) var link: LinkState = .idle
    @Published private(set) var error: String?
    @Published private(set) var unit: ForceUnit = .kg

    private var source: ForceSource?
    private var session: ForceSession?
    private let keepAlive = WorkoutKeepAlive()
    private var noStreamTimeout: Task<Void, Never>?

    var healthAccessDenied: Bool { keepAlive.denied }

    /// Shorter than upstream's 5 s default: you're standing at the board waiting.
    private let softwareTareMs: Int64 = 2_000

    /// How long to stay alive with the wrist down while nothing is streaming.
    private let noStreamGrace: Duration = .seconds(120)

    func connect(_ kind: DeviceKind) {
        disconnect()
        let src: ForceSource = switch kind {
        case .forceBoard: ForceBoardClient()
        case .progressor: ProgressorClient()
        case .whc06: WhC06Scanner()
        }
        let s = ForceSession(streamUnit: src.streamUnit,
                             displayUnit: unit,
                             activity: ActivityConfig(threshold: 2.5, durationMs: 1_000))
        src.onSample = { [weak self] raw, t in
            Task { @MainActor in self?.measurement = s.ingest(raw: raw, timestampMs: t) }
        }
        src.onState = { [weak self] state, err in
            Task { @MainActor in
                guard let self else { return }
                // Sources repeat their state; only a change may restart the countdown.
                if state != self.link { self.updateKeepAlive(state) }
                self.link = state
                self.error = err
            }
        }
        source = src
        session = s
        measurement = nil
        device = kind
        src.start()
    }

    func disconnect() {
        source?.stop()
        source = nil
        session = nil
        device = nil
        link = .idle
        error = nil
        updateKeepAlive(.idle)
    }

    /// Keep running with the wrist down while there is a stream to follow. A link that never
    /// comes up or goes quiet gets `noStreamGrace`, so a forgotten app can't drain the watch.
    private func updateKeepAlive(_ state: LinkState) {
        noStreamTimeout?.cancel()
        switch state {
        case .idle, .error: keepAlive.release()
        case .streaming: keepAlive.hold()
        case .scanning, .connecting, .disconnected:
            keepAlive.hold()
            noStreamTimeout = Task { [weak self, noStreamGrace] in
                try? await Task.sleep(for: noStreamGrace)
                if !Task.isCancelled { self?.keepAlive.release() }
            }
        }
    }

    func tare() {
        guard let s = session else { return }
        if source?.hardwareTare() == true {
            s.clearTare()
        } else {
            _ = s.tare(nowMs: nowMs(), durationMs: softwareTareMs)
        }
        s.resetStats()
    }

    func resetStats() { session?.resetStats() }

    func cycleUnit() {
        unit = unit == .kg ? .lbs : (unit == .lbs ? .n : .kg)
        session?.displayUnit = unit
    }
}
