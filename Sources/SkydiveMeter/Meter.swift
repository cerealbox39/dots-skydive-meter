import SwiftUI
import Quota

final class Meter: ObservableObject {
    @Published var pulse = false
    @Published var flights = Flights()
    @Published var reduce = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    @Published var left = 100
    @Published var idle = false
    @Published var demo = false
    @Published var resetText = "Reset unknown"
    @Published var source = "Connecting…"
    @Published var history = History()
    var hidden = false
    var safety = true
    var sound = false
    var live: Reading?
    var liveSource = "Connecting…"
    var known: Bool { demo || live != nil }
    var paused: Bool { left > 0 && left <= 50 }
    private var generation = 0
    var telemetry: String {
        guard history.drop > 0 else { return "AWAITING NEXT DROP" }
        let rate = demo ? "PROMPT" : "UPDATE"
        let eta = history.minutes.map { "~\($0)M" } ?? "—"
        return "−\(history.drop*100) FT/\(rate) · IMPACT \(eta)"
    }
    func refreshClock() {
        var text = "Reset unknown"
        if demo { text = "Simulator" }
        else if let reset = live?.reset {
            let mins = max(0,Int(reset.timeIntervalSinceNow/60))
            text = mins >= 1440 ? "Resets in \(mins/1440)d \(mins/60%24)h" : "Resets in \(mins/60)h \(mins%60)m"
        }
        if resetText != text { resetText = text }
    }
    func accept(_ reading: Reading?, _ label: String) {
        let first = live == nil
        let rollover: Bool
        if let before = live?.reset, let after = reading?.reset {
            rollover = after.timeIntervalSince(before) > 86400
        } else {
            rollover = false
        }
        if let reading { live = reading }
        liveSource = reading == nil && live != nil ? "Last known · \(label)" : label
        guard !demo else { return }
        source = liveSource
        refreshClock()
        if let reading, first || rollover || reading.left != left {
            change(reading.left, fresh: first || rollover)
        }
    }
    func toggleDemo() {
        demo.toggle()
        source = demo ? "Demo" : liveSource
        refreshClock()
        change(demo ? 100 : live?.left ?? 100, fresh: true)
    }
    func change(_ value: Int, fresh: Bool = false) {
        if fresh { history = History() }
        let previous = fresh ? value : left
        left = value
        history.record(value, at: Date())
        flights.update(value, at: Date.timeIntervalSinceReferenceDate, fresh: fresh)
        if sound && previous > value {
            let name = value == 0 ? "Funk" : previous > 50 && paused ? "Pop" : "Blow"
            let effect = NSSound(named: NSSound.Name(name))
            effect?.volume = 0.15
            effect?.play()
        }
        reveal()
    }
    func reveal() {
        generation += 1
        let current = generation
        idle = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            if current == self.generation { self.idle = true }
        }
    }
}
