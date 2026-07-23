import Foundation
import Combine

enum BatteryState: Equatable {
    case unknown
    case disconnected
    case level(Int)
}

@MainActor
final class BatteryMonitor: ObservableObject {
    @Published private(set) var state: BatteryState = .unknown
    @Published private(set) var cameraModel: String?
    @Published private(set) var lastUpdated: Date?
    @Published private(set) var isPolling: Bool = false

    var pollInterval: TimeInterval = 30

    private var timer: Timer?

    init() {
        start()
    }

    func start() {
        Task { await self.poll() }
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: pollInterval, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in await self.poll() }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func refreshNow() {
        Task { await self.poll() }
    }

    private func poll() async {
        guard !isPolling else { return }
        isPolling = true
        defer { isPolling = false }

        let (newState, model): (BatteryState, String?) = await Task.detached(priority: .utility) {
            guard let detectedModel = GPhoto2Client.detectCamera() else {
                return (BatteryState.disconnected, nil)
            }
            if let pct = GPhoto2Client.readBatteryLevel() {
                return (BatteryState.level(pct), detectedModel)
            }
            return (BatteryState.disconnected, detectedModel)
        }.value

        self.state = newState
        self.cameraModel = model
        self.lastUpdated = Date()
    }
}
