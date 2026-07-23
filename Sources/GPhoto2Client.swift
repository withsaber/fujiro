import Foundation
import Darwin

enum GPhoto2Error: Error {
    case binaryNotFound
    case processFailed(Int32, String)
}

struct GPhoto2Client {
    static let candidatePaths = [
        "/opt/homebrew/bin/gphoto2",
        "/usr/local/bin/gphoto2",
        "/opt/local/bin/gphoto2",
    ]

    static func resolveBinary() -> String? {
        for path in candidatePaths where FileManager.default.isExecutableFile(atPath: path) {
            return path
        }
        let which = run("/usr/bin/which", ["gphoto2"])
        let path = which.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
        return path.isEmpty ? nil : path
    }

    /// Detects a connected camera and returns its model name, or nil if none found.
    static func detectCamera() -> String? {
        guard let bin = resolveBinary() else { return nil }
        releaseUSBInterface()
        let result = run(bin, ["--auto-detect"], timeout: 8)
        guard result.exit == 0 else { return nil }
        let lines = result.stdout.split(separator: "\n").dropFirst(2)
        for line in lines {
            let l = line.lowercased()
            if l.contains("fuji") || l.contains("x-t") || l.contains("usb:") {
                // Extract model name — everything before "usb:" port info
                let model = String(line)
                    .replacingOccurrences(of: #"\s*usb:.*"#, with: "", options: .regularExpression)
                    .trimmingCharacters(in: .whitespaces)
                return model.isEmpty ? "Fujifilm Camera" : model
            }
        }
        return nil
    }

    static func readBatteryLevel() -> Int? {
        guard let bin = resolveBinary() else { return nil }
        releaseUSBInterface()
        let keys = ["/main/status/batterylevel", "batterylevel", "/main/status/batterylevel1"]
        for key in keys {
            let result = run(bin, ["--get-config", key], timeout: 8)
            if result.exit == 0, let pct = parsePercentage(from: result.stdout) {
                return pct
            }
        }
        return nil
    }

    /// macOS's `ptpcamerad` launchd daemon claims the USB interface as soon
    /// as a PTP camera is plugged in, preventing gphoto2 from talking to it.
    /// `killall ptpcamerad` returns success without actually killing it on
    /// recent macOS, so we send SIGKILL by PID. launchd will respawn it after
    /// our gphoto2 call finishes — that's fine; we kill it again next poll.
    private static func releaseUSBInterface() {
        let pgrep = run("/usr/bin/pgrep", ["-x", "ptpcamerad"], timeout: 2)
        let pids = pgrep.stdout
            .split(separator: "\n")
            .compactMap { Int32($0.trimmingCharacters(in: .whitespaces)) }
        for pid in pids {
            _ = kill(pid, SIGKILL)
        }
        if !pids.isEmpty {
            Thread.sleep(forTimeInterval: 0.15)
        }
    }

    private static func parsePercentage(from output: String) -> Int? {
        for line in output.split(separator: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard trimmed.lowercased().hasPrefix("current:") else { continue }
            let value = trimmed.dropFirst("current:".count)
                .trimmingCharacters(in: .whitespaces)
                .replacingOccurrences(of: "%", with: "")
            if let n = Int(value) { return max(0, min(100, n)) }
            let digits = value.prefix { $0.isNumber }
            if let n = Int(digits) { return max(0, min(100, n)) }
        }
        return nil
    }

    @discardableResult
    private static func run(_ launchPath: String, _ args: [String], timeout: TimeInterval = 5) -> (exit: Int32, stdout: String, stderr: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: launchPath)
        process.arguments = args
        let outPipe = Pipe()
        let errPipe = Pipe()
        process.standardOutput = outPipe
        process.standardError = errPipe
        do { try process.run() } catch {
            return (-1, "", "\(error)")
        }
        let deadline = Date().addingTimeInterval(timeout)
        while process.isRunning && Date() < deadline {
            Thread.sleep(forTimeInterval: 0.05)
        }
        if process.isRunning {
            process.terminate()
            return (-1, "", "timeout")
        }
        let out = String(data: outPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        let err = String(data: errPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        return (process.terminationStatus, out, err)
    }
}
