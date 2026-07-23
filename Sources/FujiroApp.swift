import SwiftUI

@main
struct FujiroApp: App {
    @StateObject private var monitor = BatteryMonitor()

    var body: some Scene {
        MenuBarExtra {
            MenuView(monitor: monitor)
        } label: {
            label(for: monitor.state)
        }
        .menuBarExtraStyle(.window)
    }

    @ViewBuilder
    private func label(for state: BatteryState) -> some View {
        switch state {
        case .unknown:
            Image(systemName: "camera")
        case .disconnected:
            Image(systemName: "camera")
                .opacity(0.35)
        case .level(let pct):
            HStack(spacing: 4) {
                Image(systemName: symbolName(for: pct))
                Text("\(pct)%")
            }
        }
    }

    private func symbolName(for pct: Int) -> String {
        switch pct {
        case ..<13:  return "battery.0"
        case ..<38:  return "battery.25"
        case ..<63:  return "battery.50"
        case ..<88:  return "battery.75"
        default:     return "battery.100"
        }
    }
}
