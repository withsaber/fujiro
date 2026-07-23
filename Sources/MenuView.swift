import SwiftUI

struct MenuView: View {
    @ObservedObject var monitor: BatteryMonitor

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            switch monitor.state {
            case .unknown:
                Text("Checking…").font(.headline)
            case .disconnected:
                Text("No camera connected").font(.headline)
                Text("Plug in your Fujifilm camera via USB")
                    .font(.caption).foregroundStyle(.secondary)
            case .level(let pct):
                HStack(alignment: .firstTextBaseline) {
                    Text("\(pct)%").font(.headline)
                    Text(batteryLabel(for: pct))
                        .font(.caption).foregroundStyle(.secondary)
                }
                Text(monitor.cameraModel ?? "Fujifilm Camera")
                    .font(.caption).foregroundStyle(.secondary)
            }

            if let last = monitor.lastUpdated {
                Text("Updated \(Self.relative(last))")
                    .font(.caption2).foregroundStyle(.secondary)
            }

            Divider()

            Button("Refresh now") { monitor.refreshNow() }
                .keyboardShortcut("r")
            Button("Quit Fujiro") { NSApplication.shared.terminate(nil) }
                .keyboardShortcut("q")
        }
        .padding(10)
        .frame(minWidth: 220)
    }

    private func batteryLabel(for pct: Int) -> String {
        switch pct {
        case ..<15:  return "Low"
        case ..<35:  return "Getting low"
        case ..<65:  return "Good"
        case ..<90:  return "Plenty"
        default:     return "Full"
        }
    }

    private static func relative(_ date: Date) -> String {
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .short
        return f.localizedString(for: date, relativeTo: Date())
    }
}
